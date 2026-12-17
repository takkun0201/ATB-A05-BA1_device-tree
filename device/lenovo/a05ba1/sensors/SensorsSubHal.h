/*
 * Sensors sub-HAL for the TAB-A05 (Benesse) Android 14 port.
 *
 * Exposes the board's ST LIS2DW12 or LIS2DH accelerometer via the mainline
 * IIO st_accel driver, to the Android sensors multihal (HAL 2.1 sub-HAL
 * interface). The stock vendor stack (MTK HIDL 1.0 sensors HAL bound to
 * the 4.14 in-kernel sensor framework) cannot be reused with the 5.15
 * IIO driver, so this sub-HAL bridges IIO sysfs to sensor events.
 */

#pragma once

#include <V2_1/SubHal.h>

#include <atomic>
#include <condition_variable>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

using ::android::hardware::sensors::V1_0::OperationMode;
using ::android::hardware::sensors::V1_0::RateLevel;
using ::android::hardware::sensors::V1_0::Result;
using ::android::hardware::sensors::V2_1::Event;
using ::android::hardware::sensors::V2_1::SensorInfo;

namespace android {
namespace hardware {
namespace sensors {
namespace V2_1 {
namespace implementation {

class A05SensorsSubHal;

// Polling accelerometer reader backed by one IIO device's sysfs nodes.
class AccelSensor {
  public:
    explicit AccelSensor(A05SensorsSubHal* hal);
    ~AccelSensor();

    const SensorInfo& getSensorInfo() const { return mSensorInfo; }
    bool available() const { return !mIioDir.empty(); }

    void batch(int64_t samplingPeriodNs);
    Result activate(bool enabled);
    Result flush();

  private:
    void run();
    bool readSample(float* x, float* y, float* z);
    void applySamplingFrequency(int64_t periodNs);  // mMutex held

    A05SensorsSubHal* mHal;
    SensorInfo mSensorInfo;

    std::string mIioDir;
    double mScale = 9.80665 / 1024.0;  // fallback: ~1024 counts per g
    bool mBdSensor = false;
    int mFdX = -1;
    int mFdY = -1;
    int mFdZ = -1;
    long mFrequencyHz = 0;

    std::mutex mMutex;
    std::condition_variable mCv;
    std::thread mThread;
    bool mThreadRunning = false;
    bool mEnabled = false;
    int64_t mSamplingPeriodNs = 200 * 1000 * 1000;  // 200 ms until batch()
};

class A05SensorsSubHal : public ISensorsSubHal {
  public:
    A05SensorsSubHal();

    // ISensors (2.1) / ISensorsSubHal
    Return<void> getSensorsList_2_1(getSensorsList_2_1_cb _hidl_cb) override;
    Return<Result> setOperationMode(OperationMode mode) override;
    Return<Result> activate(int32_t sensorHandle, bool enabled) override;
    Return<Result> batch(int32_t sensorHandle, int64_t samplingPeriodNs,
                         int64_t maxReportLatencyNs) override;
    Return<Result> flush(int32_t sensorHandle) override;
    Return<Result> injectSensorData_2_1(const Event& event) override;
    Return<void> registerDirectChannel(const V1_0::SharedMemInfo& mem,
                                       registerDirectChannel_cb _hidl_cb) override;
    Return<Result> unregisterDirectChannel(int32_t channelHandle) override;
    Return<void> configDirectReport(int32_t sensorHandle, int32_t channelHandle,
                                    const RateLevel rate,
                                    configDirectReport_cb _hidl_cb) override;
    Return<void> debug(const hidl_handle& fd, const hidl_vec<hidl_string>& args) override;
    const std::string getName() override { return "A05BA IIO Sensors SubHAL"; }
    Return<Result> initialize(const sp<IHalProxyCallback>& halProxyCallback) override;

    // Used by AccelSensor to hand events to the HalProxy.
    void postEvents(const std::vector<Event>& events, bool wakeup);

  private:
    sp<IHalProxyCallback> mCallback;
    AccelSensor mSensor;
    OperationMode mMode = OperationMode::NORMAL;
};

}  // namespace implementation
}  // namespace V2_1
}  // namespace sensors
}  // namespace hardware
}  // namespace android
