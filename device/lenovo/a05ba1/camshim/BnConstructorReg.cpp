/*
 * Loads the stock vendor.mediatek.hardware.camera.*@1.0 libraries (running
 * their static initialisers, which register Bn constructors into the legacy
 * global) and copies those entries into the map Android 16's libhidlbase
 * actually consults (getBnConstructorMap()).  camerahalserver gets this
 * library added as a NEEDED entry.
 */
#define LOG_TAG "camshim"

#include <dlfcn.h>
#include <hidl/Static.h>
#include <log/log.h>

#include "BnConstructorMap.h"

namespace {

const char* const kLegacyHidlLibs[] = {
        "vendor.mediatek.hardware.camera.ccap@1.0.so",
        "vendor.mediatek.hardware.camera.frhandler@1.0.so",
        "vendor.mediatek.hardware.camera.lomoeffect@1.0.so",
        "vendor.mediatek.hardware.camera.security@1.0.so",
};

__attribute__((constructor)) void copyLegacyBnConstructors() {
    for (const char* lib : kLegacyHidlLibs) {
        if (!dlopen(lib, RTLD_NOW)) ALOGW("dlopen %s: %s", lib, dlerror());
    }

    auto& legacy = camshim::legacyBnConstructorMap();
    std::lock_guard<std::mutex> lock(legacy.mutex);
    for (auto& [descriptor, ctor] : legacy.map) {
        android::hardware::details::getBnConstructorMap().set(
                std::string(descriptor), camshim::BnConstructor(ctor));
        ALOGI("registered legacy Bn constructor for %s", descriptor.c_str());
    }
}

}  // namespace
