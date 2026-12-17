/*
 * Sensors sub-HAL for the TAB-A05 (Benesse) Android 14 port.
 * See SensorsSubHal.h for the rationale.
 */

#include "SensorsSubHal.h"

#include <log/log.h>
#include <utils/SystemClock.h>

#include <dirent.h>
#include <fcntl.h>
#include <unistd.h>

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <cstring>

using ::android::hardware::sensors::V1_0::MetaDataEventType;
using ::android::hardware::sensors::V1_0::SensorStatus;
using ::android::hardware::sensors::V2_1::SensorType;

namespace android {
namespace hardware {
namespace sensors {
namespace V2_1 {
namespace implementation {

namespace {

constexpr int32_t kAccelHandle = 1;
constexpr int64_t kFastestPeriodNs = 66'667'000;
constexpr int64_t kSlowestPeriodNs = 1'000'000'000;
// Each of the three IIO raw reads starts a two-period conversion. Allow
// another two periods for scheduling and I2C overhead.
constexpr int64_t kDirectReadPeriods = 8;
constexpr int32_t kRawAccelRange = 2048;  // signed 12-bit sample

bool readTextFile(const std::string& path, std::string* out) {
    int fd = open(path.c_str(), O_RDONLY);
    if (fd < 0) return false;
    char buf[256];
    ssize_t n = read(fd, buf, sizeof(buf) - 1);
    close(fd);
    if (n <= 0) return false;
    buf[n] = '\0';
    *out = buf;
    return true;
}

std::string trim(const std::string& s) {
    size_t b = s.find_first_not_of(" \t\r\n");
    if (b == std::string::npos) return "";
    size_t e = s.find_last_not_of(" \t\r\n");
    return s.substr(b, e - b + 1);
}

// Finds /sys/bus/iio/devices/iio:deviceN whose "name" file equals devName.
std::string findIioDevice(const char* devName) {
    DIR* dir = opendir("/sys/bus/iio/devices");
    if (dir == nullptr) return "";
    std::string result;
    struct dirent* ent;
    while ((ent = readdir(dir)) != nullptr) {
        if (strncmp(ent->d_name, "iio:device", 10) != 0) continue;
        std::string path = std::string("/sys/bus/iio/devices/") + ent->d_name;
        std::string name;
        if (readTextFile(path + "/name", &name) && trim(name) == devName) {
            result = path;
            break;
        }
    }
    closedir(dir);
    return result;
}

bool readLongFromFd(int fd, long* value) {
    char buf[32];
    ssize_t n = pread(fd, buf, sizeof(buf) - 1, 0);
    if (n <= 0) return false;
    buf[n] = '\0';
    *value = strtol(buf, nullptr, 10);
    return true;
}

}  // namespace

// ---------------------------------------------------------------- AccelSensor

AccelSensor::AccelSensor(A05SensorsSubHal* hal) : mHal(hal) {
    mSensorInfo.sensorHandle = kAccelHandle;
    mSensorInfo.vendor = "STMicroelectronics";
    mSensorInfo.version = 1;
    mSensorInfo.type = SensorType::ACCELEROMETER;
    mSensorInfo.typeAsString = "android.sensor.accelerometer";
    mSensorInfo.power = 0.001f;  // mA, nominal
    mSensorInfo.minDelay = kFastestPeriodNs / 1000;
    mSensorInfo.fifoReservedEventCount = 0;
    mSensorInfo.fifoMaxEventCount = 0;
    mSensorInfo.requiredPermission = "";
    mSensorInfo.maxDelay = kSlowestPeriodNs / 1000;
    mSensorInfo.flags = 0;           // continuous, non-wake-up

    mIioDir = findIioDevice("lis2dw12");
    if (mIioDir.empty()) {
        mIioDir = findIioDevice("lis2dh12_accel");
        mBdSensor = !mIioDir.empty();
    }
    if (mIioDir.empty()) {
        ALOGE("A05 accelerometer IIO device not found");
        return;
    }
    mSensorInfo.name = mBdSensor ? "LIS2DH Accelerometer" : "LIS2DW12 Accelerometer";
    mFdX = open((mIioDir + "/in_accel_x_raw").c_str(), O_RDONLY);
    mFdY = open((mIioDir + "/in_accel_y_raw").c_str(), O_RDONLY);
    mFdZ = open((mIioDir + "/in_accel_z_raw").c_str(), O_RDONLY);
    if (mFdX < 0 || mFdY < 0 || mFdZ < 0) {
        ALOGE("failed to open accel raw nodes under %s", mIioDir.c_str());
        mIioDir.clear();
        return;
    }
    std::string scaleText;
    if (readTextFile(mIioDir + "/in_accel_x_scale", &scaleText)) {
        double parsed = strtod(trim(scaleText).c_str(), nullptr);
        if (parsed > 0) mScale = parsed;
    }
    mSensorInfo.resolution = static_cast<float>(mScale);
    mSensorInfo.maxRange = kRawAccelRange * mSensorInfo.resolution;
    ALOGI("A05 accelerometer at %s, scale=%f", mIioDir.c_str(), mScale);
}

AccelSensor::~AccelSensor() {
    activate(false);
    if (mFdX >= 0) close(mFdX);
    if (mFdY >= 0) close(mFdY);
    if (mFdZ >= 0) close(mFdZ);
}

void AccelSensor::batch(int64_t samplingPeriodNs) {
    {
        std::lock_guard<std::mutex> lock(mMutex);
        mSamplingPeriodNs = std::clamp(samplingPeriodNs, kFastestPeriodNs, kSlowestPeriodNs);
        if (mEnabled) applySamplingFrequency(mSamplingPeriodNs);
    }
    mCv.notify_all();
}

Result AccelSensor::activate(bool enabled) {
    if (!available()) return Result::BAD_VALUE;
    std::thread toJoin;
    {
        std::lock_guard<std::mutex> lock(mMutex);
        if (enabled == mEnabled) return Result::OK;
        mEnabled = enabled;
        if (enabled && !mThreadRunning) {
            applySamplingFrequency(mSamplingPeriodNs);
            mThreadRunning = true;
            mThread = std::thread(&AccelSensor::run, this);
        } else if (!enabled && mThreadRunning) {
            toJoin = std::move(mThread);
            mThreadRunning = false;
        }
    }
    mCv.notify_all();
    if (toJoin.joinable()) toJoin.join();
    return Result::OK;
}

Result AccelSensor::flush() {
    {
        std::lock_guard<std::mutex> lock(mMutex);
        if (!mEnabled) return Result::BAD_VALUE;
    }
    Event event;
    event.timestamp = ::android::elapsedRealtimeNano();
    event.sensorHandle = kAccelHandle;
    event.sensorType = SensorType::META_DATA;
    event.u.meta.what = MetaDataEventType::META_DATA_FLUSH_COMPLETE;
    mHal->postEvents({event}, false);
    return Result::OK;
}

void AccelSensor::applySamplingFrequency(int64_t periodNs) {
    std::string availText;
    if (!readTextFile(mIioDir + "/sampling_frequency_available", &availText)) {
        ALOGE("Cannot read the A05 accelerometer sampling frequency list");
        return;
    }
    const auto desired = (kDirectReadPeriods * kSlowestPeriodNs + periodNs - 1) / periodNs;
    long best = -1;
    long largest = -1;
    const char* p = availText.c_str();
    while (*p) {
        char* end = nullptr;
        long v = strtol(p, &end, 10);
        if (end == p) break;
        p = end;
        if (v > largest) largest = v;
        if (v >= desired && (best < 0 || v < best)) best = v;
    }
    long chosen = (best > 0) ? best : largest;
    if (chosen <= 0 || chosen == mFrequencyHz) return;
    int fd = open((mIioDir + "/sampling_frequency").c_str(), O_WRONLY | O_CLOEXEC);
    if (fd < 0) {
        ALOGE("Cannot open the LIS2DW12 sampling frequency: %s", strerror(errno));
        return;
    }
    const auto value = std::to_string(chosen);
    if (TEMP_FAILURE_RETRY(write(fd, value.data(), value.size())) ==
        static_cast<ssize_t>(value.size())) {
        mFrequencyHz = chosen;
    } else {
        ALOGE("Cannot set LIS2DW12 sampling frequency to %ld Hz: %s", chosen, strerror(errno));
    }
    close(fd);
}

bool AccelSensor::readSample(float* x, float* y, float* z) {
    long raw[3];
    if (!readLongFromFd(mFdX, &raw[0]) || !readLongFromFd(mFdY, &raw[1]) ||
        !readLongFromFd(mFdZ, &raw[2])) {
        return false;
    }
    // Panel mounting orientation fixed (DT rotation): same axis mapping for every
    // sensor variant, no per-model sign flip (mBdSensor).
    *x = static_cast<float>(-raw[1] * mScale);
    *y = static_cast<float>( raw[0] * mScale);
    *z = static_cast<float>( raw[2] * mScale);
    return true;
}

void AccelSensor::run() {
    while (true) {
        int64_t periodNs;
        {
            std::lock_guard<std::mutex> lock(mMutex);
            if (!mEnabled) break;
            periodNs = mSamplingPeriodNs;
        }
        const auto deadline = std::chrono::steady_clock::now() + std::chrono::nanoseconds(periodNs);
        float x, y, z;
        if (readSample(&x, &y, &z)) {
            Event event;
            event.timestamp = ::android::elapsedRealtimeNano();
            event.sensorHandle = kAccelHandle;
            event.sensorType = SensorType::ACCELEROMETER;
            event.u.vec3.x = x;
            event.u.vec3.y = y;
            event.u.vec3.z = z;
            event.u.vec3.status = SensorStatus::ACCURACY_HIGH;
            mHal->postEvents({event}, false);
        }
        std::unique_lock<std::mutex> lock(mMutex);
        mCv.wait_until(lock, deadline, [&] { return !mEnabled || mSamplingPeriodNs != periodNs; });
        if (!mEnabled) break;
    }
}

// ------------------------------------------------------------- A05SensorsSubHal

A05SensorsSubHal::A05SensorsSubHal() : mSensor(this) {}

Return<void> A05SensorsSubHal::getSensorsList_2_1(getSensorsList_2_1_cb _hidl_cb) {
    std::vector<SensorInfo> sensors;
    if (mSensor.available()) {
        sensors.push_back(mSensor.getSensorInfo());
    }
    _hidl_cb(sensors);
    return Void();
}

Return<Result> A05SensorsSubHal::setOperationMode(OperationMode mode) {
    if (mode == OperationMode::DATA_INJECTION) {
        return Result::INVALID_OPERATION;
    }
    mMode = mode;
    return Result::OK;
}

Return<Result> A05SensorsSubHal::activate(int32_t sensorHandle, bool enabled) {
    if (sensorHandle != kAccelHandle) return Result::BAD_VALUE;
    return mSensor.activate(enabled);
}

Return<Result> A05SensorsSubHal::batch(int32_t sensorHandle, int64_t samplingPeriodNs,
                                       int64_t /* maxReportLatencyNs */) {
    if (sensorHandle != kAccelHandle) return Result::BAD_VALUE;
    mSensor.batch(samplingPeriodNs);
    return Result::OK;
}

Return<Result> A05SensorsSubHal::flush(int32_t sensorHandle) {
    if (sensorHandle != kAccelHandle) return Result::BAD_VALUE;
    return mSensor.flush();
}

Return<Result> A05SensorsSubHal::injectSensorData_2_1(const Event& /* event */) {
    return Result::INVALID_OPERATION;
}

Return<void> A05SensorsSubHal::registerDirectChannel(const V1_0::SharedMemInfo& /* mem */,
                                                     registerDirectChannel_cb _hidl_cb) {
    _hidl_cb(Result::INVALID_OPERATION, 0);
    return Void();
}

Return<Result> A05SensorsSubHal::unregisterDirectChannel(int32_t /* channelHandle */) {
    return Result::INVALID_OPERATION;
}

Return<void> A05SensorsSubHal::configDirectReport(int32_t /* sensorHandle */,
                                                  int32_t /* channelHandle */,
                                                  const RateLevel /* rate */,
                                                  configDirectReport_cb _hidl_cb) {
    _hidl_cb(Result::INVALID_OPERATION, 0);
    return Void();
}

Return<void> A05SensorsSubHal::debug(const hidl_handle& fd,
                                     const hidl_vec<hidl_string>& /* args */) {
    const native_handle_t* handle = fd.getNativeHandle();
    if (handle != nullptr && handle->numFds >= 1) {
        dprintf(handle->data[0], "A05BA IIO Sensors SubHAL: lis2dw12 available=%d\n",
                mSensor.available() ? 1 : 0);
    }
    return Void();
}

Return<Result> A05SensorsSubHal::initialize(
        const sp<IHalProxyCallback>& halProxyCallback) {
    mCallback = halProxyCallback;
    mMode = OperationMode::NORMAL;
    mSensor.activate(false);
    return Result::OK;
}

void A05SensorsSubHal::postEvents(const std::vector<Event>& events, bool wakeup) {
    if (mCallback == nullptr || events.empty()) return;
    mCallback->postEvents(events, mCallback->createScopedWakelock(wakeup));
}

}  // namespace implementation
}  // namespace V2_1
}  // namespace sensors
}  // namespace hardware
}  // namespace android

using ::android::hardware::sensors::V2_1::implementation::A05SensorsSubHal;
using ::android::hardware::sensors::V2_1::implementation::ISensorsSubHal;

extern "C" ISensorsSubHal* sensorsHalGetSubHal_2_1(uint32_t* version) {
    // Intentionally leaked: the HalProxy keeps the pointer for the life of
    // the process.
    static A05SensorsSubHal* impl = new A05SensorsSubHal();
    *version = SUB_HAL_2_1_VERSION;
    return impl;
}
