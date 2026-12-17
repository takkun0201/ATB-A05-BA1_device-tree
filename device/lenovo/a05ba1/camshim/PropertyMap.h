/*
 * android::PropertyMap as it was in Android 9 system/core/libutils, kept
 * ABI-identical for the stock vendor camera libraries.
 */
#pragma once

#include <utils/Errors.h>
#include <utils/KeyedVector.h>
#include <utils/String8.h>
#include <utils/Tokenizer.h>

namespace android {

class PropertyMap {
public:
    PropertyMap();
    ~PropertyMap();

    void clear();
    void addProperty(const String8& key, const String8& value);
    bool hasProperty(const String8& key) const;
    bool tryGetProperty(const String8& key, String8& outValue) const;
    bool tryGetProperty(const String8& key, bool& outValue) const;
    bool tryGetProperty(const String8& key, int32_t& outValue) const;
    bool tryGetProperty(const String8& key, float& outValue) const;
    void addAll(const PropertyMap* map);
    inline const KeyedVector<String8, String8>& getProperties() const { return mProperties; }
    static status_t load(const String8& filename, PropertyMap** outMap);

private:
    class Parser {
        PropertyMap* mMap;
        Tokenizer* mTokenizer;

    public:
        Parser(PropertyMap* map, Tokenizer* tokenizer);
        ~Parser();
        status_t parse();
    };

    KeyedVector<String8, String8> mProperties;
};

}  // namespace android
