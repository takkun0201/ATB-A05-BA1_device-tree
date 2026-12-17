/*
 * Stand-in for the stock MediaTek libgralloc_extra.so.
 *
 * The stock library reads MTK gralloc private handles (data[0] = GED fd,
 * data[1] = ion fd, fixed int fields) and asks the GED kernel driver for the
 * rest.  Android 16 here runs the Arm Mali gralloc, whose handle is different
 * and has no GED, so answer the queries the stock camera libraries make from
 * the standard mapper metadata instead (GraphicBufferMapper):
 *
 *   query  0x01 ION fd            -> data[0], the Mali dma-buf fd
 *   query  0x0a/0x0b width/height
 *   query  0x0c stride (pixels)    -> plane 0 stride / bytes per sample
 *   query  0x0d vertical stride    -> rows of plane 0
 *   query  0x0e alloc size
 *   query  0x0f format             -> resolved HAL format
 *   query  0x10 usage (32-bit), 0x33/0x34 producer/consumer usage (64-bit)
 *   query  0x64 SF info            -> zeroed (it only carries display hints)
 *   perform 0x64 set SF info       -> accepted, nothing to store
 *   anything else (GED / video PQ info such as 0x6c) -> error, as the stock
 *   library returns when GED cannot answer; the callers log and carry on.
 *
 * The codes and field meanings come from disassembling the stock
 * libgralloc_extra.so (its gralloc_extra_query jump table) and its callers.
 */
#define LOG_TAG "camshim-gralloc_extra"

#include <cutils/native_handle.h>
#include <log/log.h>
#include <string.h>
#include <system/graphics.h>
#include <ui/GraphicBufferMapper.h>

#include <vector>

using android::GraphicBufferMapper;

namespace {

constexpr int GE_OK = 0;
constexpr int GE_ERROR = -5;  // stock GRALLOC_EXTRA_ERROR (0xfffffffb)
constexpr int GE_NOT_SUPPORTED = -1;

enum : int {
    GE_GET_ION_FD = 0x01,
    GE_GET_WIDTH = 0x0a,
    GE_GET_HEIGHT = 0x0b,
    GE_GET_STRIDE = 0x0c,
    GE_GET_VERTICAL_STRIDE = 0x0d,
    GE_GET_ALLOC_SIZE = 0x0e,
    GE_GET_FORMAT = 0x0f,
    GE_GET_USAGE = 0x10,
    GE_GET_PRODUCER_USAGE = 0x33,
    GE_GET_CONSUMER_USAGE = 0x34,
    GE_SF_INFO = 0x64,
};

// gralloc_extra_ion_sf_info_t: the callers keep it in 64 bytes on the stack;
// the stock sf_set_status / sf_set_status2 touch offsets 0x24 and 0x38.
constexpr size_t kSfInfoSize = 0x40;

// DRM fourccs reported by the Mali mapper (from drm_fourcc.h; spelled out
// to avoid depending on libdrm headers in the vendor build).
constexpr uint32_t fourcc(char a, char b, char c, char d) {
    return static_cast<uint32_t>(a) | static_cast<uint32_t>(b) << 8 |
           static_cast<uint32_t>(c) << 16 | static_cast<uint32_t>(d) << 24;
}
constexpr uint32_t DRM_FORMAT_NV12 = fourcc('N', 'V', '1', '2');
constexpr uint32_t DRM_FORMAT_NV21 = fourcc('N', 'V', '2', '1');
constexpr uint32_t DRM_FORMAT_YVU420 = fourcc('Y', 'V', '1', '2');
constexpr uint32_t DRM_FORMAT_YUYV = fourcc('Y', 'U', 'Y', 'V');
constexpr uint32_t DRM_FORMAT_ABGR8888 = fourcc('A', 'B', '2', '4');
constexpr uint32_t DRM_FORMAT_XBGR8888 = fourcc('X', 'B', '2', '4');

int32_t resolvedFormat(buffer_handle_t h) {
    GraphicBufferMapper& m = GraphicBufferMapper::get();
    android::ui::PixelFormat req = android::ui::PixelFormat::RGBA_8888;
    if (m.getPixelFormatRequested(h, &req) != android::OK) return -1;
    int32_t format = static_cast<int32_t>(req);
    if (format != HAL_PIXEL_FORMAT_IMPLEMENTATION_DEFINED &&
        format != HAL_PIXEL_FORMAT_YCbCr_420_888) {
        return format;
    }
    // Resolve the flexible formats to what the allocator actually picked.
    uint32_t fcc = 0;
    if (m.getPixelFormatFourCC(h, &fcc) != android::OK) return format;
    switch (fcc) {
        case DRM_FORMAT_NV21:
            return HAL_PIXEL_FORMAT_YCrCb_420_SP;
        case DRM_FORMAT_NV12:
            // The stock HAL (libmtkcam_grallocutils queryStaticInfo) rejects
            // 0x3231564E; its only 2-plane 4:2:0 format is NV21.  NV12 has the
            // same plane geometry with U/V swapped, so report NV21 to get the
            // pipeline running; the chroma order is fixed separately.
            return HAL_PIXEL_FORMAT_YCrCb_420_SP;
        case DRM_FORMAT_YVU420:
            return HAL_PIXEL_FORMAT_YV12;
        case DRM_FORMAT_YUYV:
            return HAL_PIXEL_FORMAT_YCbCr_422_I;
        case DRM_FORMAT_ABGR8888:
            return HAL_PIXEL_FORMAT_RGBA_8888;
        case DRM_FORMAT_XBGR8888:
            return HAL_PIXEL_FORMAT_RGBX_8888;
        default:
            ALOGW("unmapped fourcc %#x for format %#x", fcc, format);
            return format;
    }
}

bool planeLayouts(buffer_handle_t h, std::vector<android::ui::PlaneLayout>* out) {
    return GraphicBufferMapper::get().getPlaneLayouts(h, out) == android::OK &&
           !out->empty();
}

int queryImpl(buffer_handle_t h, int attr, void* out) {
    GraphicBufferMapper& m = GraphicBufferMapper::get();
    uint64_t v64 = 0;

    switch (attr) {
        case GE_GET_ION_FD:
            if (h->numFds < 1) return GE_ERROR;
            *static_cast<int*>(out) = h->data[0];
            return GE_OK;
        case GE_GET_WIDTH:
            if (m.getWidth(h, &v64) != android::OK) return GE_ERROR;
            *static_cast<int*>(out) = static_cast<int>(v64);
            return GE_OK;
        case GE_GET_HEIGHT:
            if (m.getHeight(h, &v64) != android::OK) return GE_ERROR;
            *static_cast<int*>(out) = static_cast<int>(v64);
            return GE_OK;
        case GE_GET_STRIDE: {
            std::vector<android::ui::PlaneLayout> pl;
            if (!planeLayouts(h, &pl)) return GE_ERROR;
            int64_t bytesPerSample = pl[0].sampleIncrementInBits / 8;
            if (bytesPerSample <= 0) bytesPerSample = 1;
            *static_cast<int*>(out) = static_cast<int>(pl[0].strideInBytes / bytesPerSample);
            return GE_OK;
        }
        case GE_GET_VERTICAL_STRIDE: {
            std::vector<android::ui::PlaneLayout> pl;
            if (!planeLayouts(h, &pl)) return GE_ERROR;
            int64_t rows = pl[0].heightInSamples;
            // multi-plane YUV: rows up to where the next plane starts
            if (pl.size() > 1 && pl[0].strideInBytes > 0 &&
                pl[1].offsetInBytes > pl[0].offsetInBytes) {
                rows = (pl[1].offsetInBytes - pl[0].offsetInBytes) / pl[0].strideInBytes;
            }
            *static_cast<int*>(out) = static_cast<int>(rows);
            return GE_OK;
        }
        case GE_GET_ALLOC_SIZE:
            if (m.getAllocationSize(h, &v64) != android::OK) return GE_ERROR;
            *static_cast<int*>(out) = static_cast<int>(v64);
            return GE_OK;
        case GE_GET_FORMAT: {
            int32_t f = resolvedFormat(h);
            if (f < 0) return GE_ERROR;
            *static_cast<int*>(out) = f;
            return GE_OK;
        }
        case GE_GET_USAGE:
            if (m.getUsage(h, &v64) != android::OK) return GE_ERROR;
            *static_cast<int*>(out) = static_cast<int>(v64);
            return GE_OK;
        case GE_GET_PRODUCER_USAGE:
        case GE_GET_CONSUMER_USAGE:
            if (m.getUsage(h, &v64) != android::OK) return GE_ERROR;
            *static_cast<uint64_t*>(out) = v64;
            return GE_OK;
        case GE_SF_INFO:
            memset(out, 0, kSfInfoSize);
            return GE_OK;
        default:
            return GE_ERROR;
    }
}

}  // namespace

extern "C" {

int gralloc_extra_query(buffer_handle_t handle, int attribute, void* out) {
    if (!handle || !out || handle->version != sizeof(native_handle_t)) {
        ALOGE("gralloc_extra_query with bad handle %p", handle);
        return GE_ERROR;
    }
    int ret = queryImpl(handle, attribute, out);
    if (ret != GE_OK) ALOGV("query %#x unsupported or failed", attribute);
    return ret;
}

int gralloc_extra_perform(buffer_handle_t handle, int attribute, void* /* in */) {
    if (!handle) return GE_ERROR;
    // Only SF info updates are used; there is no GED to store them in.
    return attribute == GE_SF_INFO ? GE_OK : GE_ERROR;
}

// Same as the stock implementation: update bits of the status words.
int gralloc_extra_sf_set_status(void* sf_info, int mask, int value) {
    uint32_t* s = reinterpret_cast<uint32_t*>(static_cast<char*>(sf_info) + 0x24);
    *s = (*s & ~static_cast<uint32_t>(mask)) | (static_cast<uint32_t>(value & mask));
    return GE_OK;
}

int gralloc_extra_sf_set_status2(void* sf_info, int mask, int value) {
    uint32_t* s = reinterpret_cast<uint32_t*>(static_cast<char*>(sf_info) + 0x38);
    *s = (*s & ~static_cast<uint32_t>(mask)) | (static_cast<uint32_t>(value & mask));
    return GE_OK;
}

int gralloc_extra_get_platform_format(int format, uint64_t /* usage */) {
    return format;
}

int gralloc_extra_need_resident(buffer_handle_t /* handle */) {
    return 0;
}

}  // extern "C"

/*
 * Keep the per-sensor tuning libraries resident.
 *
 * libcameracustom.so dlopen()s <sensor>_tuning.so / <sensor>_IdxMgr.so while
 * 3A initialises and dlclose()s them again (CAM_CUS_MSDK closeSoLibrary),
 * but Hal3AAdapter3::init keeps using data that lives in them.  On the stock
 * Android 9 they stayed mapped; Android 16's linker really unloads them, and
 * camerahalserver then crashes in pthread_mutex_unlock on a pointer into the
 * unmapped library (fault addr 0xddeeaadd) or with a smashed stack.
 *
 * This library is loaded into camerahalserver with the camera HAL, so open
 * them once here with RTLD_NODELETE: a later dlclose() then only drops a
 * reference and the code and data stay where the HAL expects them.  Missing
 * libraries (other sensors) are skipped.
 */
#include <dlfcn.h>

static void __attribute__((constructor)) camshim_pin_tuning_libs() {
    static const char* const kLibs[] = {
            "gc5035_mipi_raw_tuning.so",   "gc5035_mipi_front_raw_tuning.so",
            "gc5035_mipi_raw_IdxMgr.so",   "gc5035_mipi_front_raw_IdxMgr.so",
            "ov5675_mipi_raw_tuning.so",   "ov5675_mipi_front_raw_tuning.so",
            "ov5675_mipi_raw_IdxMgr.so",   "ov5675_mipi_front_raw_IdxMgr.so",
            "hi556_mipi_raw_rear_tuning.so", "hi556_mipi_raw_front_tuning.so",
            "hi556_mipi_raw_rear_IdxMgr.so", "hi556_mipi_raw_front_IdxMgr.so",
    };
    for (const char* lib : kLibs) {
        if (dlopen(lib, RTLD_NOW | RTLD_NODELETE)) {
            ALOGI("pinned %s", lib);
        }
    }
}
