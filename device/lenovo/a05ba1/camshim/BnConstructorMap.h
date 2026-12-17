/*
 * Storage layout of the VNDK 28 (Android 9) libhidlbase global
 *   android::hardware::details::BnConstructorMap gBnConstructorMap;
 * where BnConstructorMap was
 *   ConcurrentMap<std::string, std::function<sp<IBinder>(void*)>>
 * and ConcurrentMap held a std::mutex followed by a std::map.  The stock
 * vendor libraries inline ConcurrentMap::set() against this layout.
 */
#pragma once

#include <functional>
#include <map>
#include <mutex>
#include <string>

#include <hwbinder/IBinder.h>
#include <utils/StrongPointer.h>

namespace camshim {

using BnConstructor = std::function<android::sp<android::hardware::IBinder>(void*)>;

struct LegacyBnConstructorMap {
    mutable std::mutex mutex;
    std::map<std::string, BnConstructor> map;
};

LegacyBnConstructorMap& legacyBnConstructorMap();

}  // namespace camshim
