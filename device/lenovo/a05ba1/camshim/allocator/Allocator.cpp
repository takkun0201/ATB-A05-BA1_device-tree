/*
 * Passthrough android.hardware.graphics.allocator@2.0 for the stock Android 9
 * MediaTek camera HAL (libmtkcam_grallocutils aborts with "gralloc-alloc is
 * missing" without it).  Android 16 only has the AIDL allocator, so this
 * forwards to libui's GraphicBufferAllocator, which talks to it.
 *
 * Only camerahalserver loads this (passthrough, in-process).  The descriptor
 * is the one our mapper@2.1 shim's createDescriptor{,_2_1} produced:
 *   [w, h, layers, format, usage_lo(, usage_hi)]
 *
 * Handle ownership: in passthrough mode nothing dups the handles, so they are
 * only valid during the callback.  libmtkcam_grallocutils imports (clones)
 * them inside its callback (checked in the stock binary), after which we free
 * ours.
 */
#define LOG_TAG "camshim-allocator"

#include <android/hardware/graphics/allocator/2.0/IAllocator.h>
#include <log/log.h>
#include <ui/GraphicBufferAllocator.h>

#include <vector>

using android::GraphicBufferAllocator;
using android::status_t;
using android::hardware::hidl_handle;
using android::hardware::hidl_string;
using android::hardware::hidl_vec;
using android::hardware::Return;
using android::hardware::Void;
using android::hardware::graphics::allocator::V2_0::IAllocator;
using android::hardware::graphics::mapper::V2_0::BufferDescriptor;
using android::hardware::graphics::mapper::V2_0::Error;

namespace {

constexpr uint32_t kMaxCount = 64;   // the HAL asks for 1 at a time
constexpr uint32_t kMaxDim = 16384;
// HAL_PIXEL_FORMAT_BLOB (JPEG, video snapshot) is described as size x 1.
constexpr int32_t kFormatBlob = 0x21;
constexpr uint32_t kMaxBlobBytes = 64u << 20;

class CamShimAllocator : public IAllocator {
  public:
    Return<void> dumpDebugInfo(dumpDebugInfo_cb hidl_cb) override {
        hidl_cb(hidl_string("camshim allocator@2.0 -> GraphicBufferAllocator"));
        return Void();
    }

    Return<void> allocate(const BufferDescriptor& desc, uint32_t count,
                          allocate_cb hidl_cb) override {
        if ((desc.size() != 5 && desc.size() != 6) || count == 0 || count > kMaxCount) {
            hidl_cb(Error::BAD_DESCRIPTOR, 0, hidl_vec<hidl_handle>());
            return Void();
        }
        const uint32_t w = desc[0], h = desc[1], layers = desc[2];
        const int32_t format = static_cast<int32_t>(desc[3]);
        uint64_t usage = desc[4];
        if (desc.size() == 6) usage |= static_cast<uint64_t>(desc[5]) << 32;
        const bool blob = format == kFormatBlob && h == 1 && w <= kMaxBlobBytes;
        if (w == 0 || h == 0 || (!blob && (w > kMaxDim || h > kMaxDim)) || layers != 1) {
            hidl_cb(Error::BAD_DESCRIPTOR, 0, hidl_vec<hidl_handle>());
            return Void();
        }

        GraphicBufferAllocator& gba = GraphicBufferAllocator::get();
        std::vector<buffer_handle_t> raw;
        raw.reserve(count);
        uint32_t stride = 0;
        Error err = Error::NONE;
        for (uint32_t i = 0; i < count; i++) {
            buffer_handle_t hnd = nullptr;
            uint32_t s = 0;
            status_t st = gba.allocate(w, h, format, layers, usage, &hnd, &s, "camerahal");
            if ((st != android::OK || !hnd) && blob) {
                // The stock HAL asks for BLOB with only a vendor-private bit
                // (0x80000000).  mali_gralloc rejects that ("Producer and
                // consumer not identified"), so drop the private bits and say
                // what the buffer is: the camera writes it, the CPU reads and
                // writes it (JPEG encode / readback).
                constexpr uint64_t kCameraWrite = 0x20000;  // HW_CAMERA_WRITE
                constexpr uint64_t kCpuReadOften = 0x3;
                constexpr uint64_t kCpuWriteOften = 0x30;
                const uint64_t blobUsage = (usage & ~0xf0000000ull) | kCameraWrite |
                                           kCpuReadOften | kCpuWriteOften;
                hnd = nullptr;
                st = gba.allocate(w, h, format, layers, blobUsage, &hnd, &s, "camerahal");
            }
            if (st != android::OK || !hnd) {
                ALOGE("allocate %ux%u fmt=0x%x usage=0x%llx failed: %d", w, h, format,
                      (unsigned long long)usage, st);
                err = Error::NO_RESOURCES;
                break;
            }
            if (i == 0) stride = s;
            raw.push_back(hnd);
        }

        if (err == Error::NONE) {
            hidl_vec<hidl_handle> out(raw.size());
            for (size_t i = 0; i < raw.size(); i++) out[i] = hidl_handle(raw[i]);
            hidl_cb(Error::NONE, stride, out);
        } else {
            hidl_cb(err, 0, hidl_vec<hidl_handle>());
        }
        for (buffer_handle_t hnd : raw) gba.free(hnd);
        return Void();
    }
};

}  // namespace

extern "C" IAllocator* HIDL_FETCH_IAllocator(const char* /* name */) {
    return new CamShimAllocator();
}
