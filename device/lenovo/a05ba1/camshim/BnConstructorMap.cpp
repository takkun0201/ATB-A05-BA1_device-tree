/*
 * Exports android::hardware::details::gBnConstructorMap for the stock
 * vendor.mediatek.hardware.camera.*@1.0 libraries.  A variable's mangled name
 * carries no type, so this object only has to match their storage layout.
 */
#include "BnConstructorMap.h"

namespace camshim {
// Defined under the symbol name the stock libraries import.
LegacyBnConstructorMap gBnConstructorMapStorage
        __asm__("_ZN7android8hardware7details17gBnConstructorMapE");

LegacyBnConstructorMap& legacyBnConstructorMap() {
    return gBnConstructorMapStorage;
}
}  // namespace camshim
