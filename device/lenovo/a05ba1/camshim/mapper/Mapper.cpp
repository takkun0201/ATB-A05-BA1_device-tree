/*
 * Passthrough android.hardware.graphics.mapper@2.1::IMapper for the stock
 * Android 9 MediaTek camera HAL, on top of Android 16's GraphicBufferMapper
 * (which talks to the Mali native/stable-C mapper).
 *
 * FCM 7 only allows mapper 2.1/3.0/4.0, so this is declared as 2.1; 2.1
 * extends 2.0, so the HAL's IMapper@2.0::getService() finds it too.
 *
 * Only what a buffer *user* needs is implemented: import/free, lock/
 * lockYCbCr/unlock.  createDescriptor encodes the request so that an
 * allocator@2.0 client would get a well-formed descriptor, but nothing here
 * allocates.
 */
#define LOG_TAG "camshim-mapper"

#include <android-base/unique_fd.h>
#include <android/hardware/graphics/mapper/2.1/IMapper.h>
#include <log/log.h>
#include <sync/sync.h>
#include <ui/GraphicBufferMapper.h>
#include <ui/Rect.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

using android::GraphicBufferMapper;
using android::status_t;
using android::hardware::hidl_handle;
using android::hardware::hidl_vec;
using android::hardware::Return;
using android::hardware::Void;
using android::hardware::graphics::mapper::V2_0::BufferDescriptor;
using android::hardware::graphics::mapper::V2_0::Error;
using android::hardware::graphics::mapper::V2_0::YCbCrLayout;
using android::hardware::graphics::mapper::V2_1::IMapper;
using MapperRect = android::hardware::graphics::mapper::V2_0::IMapper::Rect;
using BufferDescriptorInfo_2_0 =
        android::hardware::graphics::mapper::V2_0::IMapper::BufferDescriptorInfo;

namespace {

const bool sIsCameraHal = [] {
    const char* n = getprogname();
    return n && strcmp(n, "camerahalserver") == 0;
}();

Error toError(status_t s) {
    switch (s) {
        case android::OK:
            return Error::NONE;
        case android::BAD_VALUE:
            return Error::BAD_VALUE;
        case android::NO_MEMORY:
            return Error::NO_RESOURCES;
        default:
            return Error::BAD_BUFFER;
    }
}

// The HAL hands the acquire fence in a hidl_handle; GraphicBufferMapper takes
// ownership of a dup.
int dupFence(const hidl_handle& fence) {
    const native_handle_t* h = fence.getNativeHandle();
    if (h && h->numFds == 1 && h->data[0] >= 0) return dup(h->data[0]);
    return -1;
}

android::Rect toRect(const MapperRect& r) {
    return android::Rect(r.left, r.top, r.left + r.width, r.top + r.height);
}

class CamShimMapper : public IMapper {
  public:
    Return<void> createDescriptor(const BufferDescriptorInfo_2_0& info,
                                  createDescriptor_cb hidl_cb) override {
        // Same encoding as the AOSP 2.0 default implementation.
        hidl_vec<uint32_t> desc(5);
        desc[0] = info.width;
        desc[1] = info.height;
        desc[2] = info.layerCount;
        desc[3] = static_cast<uint32_t>(info.format);
        desc[4] = static_cast<uint32_t>(info.usage);
        hidl_cb(Error::NONE, desc);
        return Void();
    }

    Return<void> createDescriptor_2_1(const BufferDescriptorInfo& info,
                                      createDescriptor_2_1_cb hidl_cb) override {
        hidl_vec<uint32_t> desc(6);
        desc[0] = info.width;
        desc[1] = info.height;
        desc[2] = info.layerCount;
        desc[3] = static_cast<uint32_t>(info.format);
        desc[4] = static_cast<uint32_t>(info.usage);
        desc[5] = static_cast<uint32_t>(info.usage >> 32);
        hidl_cb(Error::NONE, desc);
        return Void();
    }

    Return<Error> validateBufferSize(void* buffer, const BufferDescriptorInfo&,
                                     uint32_t) override {
        // The allocator already validated it; only reject null handles.
        return buffer ? Error::NONE : Error::BAD_BUFFER;
    }

    Return<void> getTransportSize(void* buffer, getTransportSize_cb hidl_cb) override {
        if (!buffer) {
            hidl_cb(Error::BAD_BUFFER, 0, 0);
            return Void();
        }
        // Android 16: returns void and leaves the outputs untouched on error
        uint32_t fds = 0, ints = 0;
        GraphicBufferMapper::get().getTransportSize(static_cast<buffer_handle_t>(buffer),
                                                    &fds, &ints);
        if (fds == 0 && ints == 0) {
            hidl_cb(Error::BAD_BUFFER, 0, 0);
            return Void();
        }
        hidl_cb(Error::NONE, fds, ints);
        return Void();
    }

    Return<void> importBuffer(const hidl_handle& raw, importBuffer_cb hidl_cb) override {
        const native_handle_t* in = raw.getNativeHandle();
        buffer_handle_t out = nullptr;
        if (!in) {
            hidl_cb(Error::BAD_BUFFER, nullptr);
            return Void();
        }
        status_t s = GraphicBufferMapper::get().importBufferNoValidate(in, &out);
        if (s != android::OK) {
            ALOGE("importBuffer failed: %d", s);
            hidl_cb(toError(s), nullptr);
            return Void();
        }
        hidl_cb(Error::NONE, const_cast<native_handle_t*>(out));
        return Void();
    }

    Return<Error> freeBuffer(void* buffer) override {
        if (!buffer) return Error::BAD_BUFFER;
        return toError(GraphicBufferMapper::get().freeBuffer(
                static_cast<buffer_handle_t>(buffer)));
    }

    Return<void> lock(void* buffer, uint64_t cpuUsage, const MapperRect& region,
                      const hidl_handle& acquireFence, lock_cb hidl_cb) override {
        void* data = nullptr;
        if (!buffer) {
            hidl_cb(Error::BAD_BUFFER, nullptr);
            return Void();
        }
        // 64-bit usage overload: producer and consumer usage alike
        status_t s = GraphicBufferMapper::get().lockAsync(
                static_cast<buffer_handle_t>(buffer), cpuUsage, cpuUsage, toRect(region),
                &data, dupFence(acquireFence));
        hidl_cb(toError(s), s == android::OK ? data : nullptr);
        return Void();
    }

    Return<void> lockYCbCr(void* buffer, uint64_t cpuUsage, const MapperRect& region,
                           const hidl_handle& acquireFence, lockYCbCr_cb hidl_cb) override {
        YCbCrLayout layout = {};
        android_ycbcr ycbcr = {};
        if (!buffer) {
            hidl_cb(Error::BAD_BUFFER, layout);
            return Void();
        }
        status_t s = GraphicBufferMapper::get().lockAsyncYCbCr(
                static_cast<buffer_handle_t>(buffer), static_cast<uint32_t>(cpuUsage),
                toRect(region), &ycbcr, dupFence(acquireFence));
        if (s == android::OK) {
            layout.y = ycbcr.y;
            layout.cb = ycbcr.cb;
            layout.cr = ycbcr.cr;
            // libgralloc_extra (camshim) reports Mali's NV12 buffers as NV21,
            // the only 2-plane 4:2:0 format the stock HAL accepts, and the HAL
            // takes the chroma plane start from cr.  Describe NV12 as NV21 so
            // the plane sizes add up (cr first, cb one byte later); the U/V
            // order swaps, as the format report already implies.  Only the
            // camera HAL process gets this; anything else loading the HIDL
            // mapper sees the true layout.
            if (sIsCameraHal && ycbcr.chroma_step == 2 && ycbcr.cb && ycbcr.cr &&
                static_cast<uint8_t*>(ycbcr.cr) == static_cast<uint8_t*>(ycbcr.cb) + 1) {
                layout.cr = ycbcr.cb;
                layout.cb = ycbcr.cr;
            }
            layout.yStride = ycbcr.ystride;
            layout.cStride = ycbcr.cstride;
            layout.chromaStep = ycbcr.chroma_step;
        }
        hidl_cb(toError(s), layout);
        return Void();
    }

    Return<void> unlock(void* buffer, unlock_cb hidl_cb) override {
        android::base::unique_fd fence;
        if (!buffer) {
            hidl_cb(Error::BAD_BUFFER, nullptr);
            return Void();
        }
        status_t s = GraphicBufferMapper::get().unlock(
                static_cast<buffer_handle_t>(buffer), &fence);
        if (s != android::OK || fence.get() < 0) {
            hidl_cb(toError(s), nullptr);
            return Void();
        }
        // Lend the release fence; the caller dups it if it wants to keep it,
        // and unique_fd closes ours afterwards.
        NATIVE_HANDLE_DECLARE_STORAGE(storage, 1, 0);
        native_handle_t* h = native_handle_init(storage, 1, 0);
        h->data[0] = fence.get();
        hidl_cb(Error::NONE, h);
        return Void();
    }
};

}  // namespace

extern "C" IMapper* HIDL_FETCH_IMapper(const char* /* name */) {
    return new CamShimMapper();
}
