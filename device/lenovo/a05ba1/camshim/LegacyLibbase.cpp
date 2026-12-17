/*
 * Android 9 libbase string helpers with their old signatures.  The stock
 * libnvram.so imports these; Android 16's libbase only has the
 * std::string_view versions.  libbase headers are deliberately not included
 * so these non-template overloads do not clash with the new declarations.
 */
#include <ctype.h>
#include <string.h>

#include <string>

namespace android {
namespace base {

bool StartsWith(const std::string& s, const char* prefix) {
    return strncmp(s.c_str(), prefix, strlen(prefix)) == 0;
}

std::string Trim(const std::string& s) {
    std::string result;

    if (s.size() == 0) {
        return result;
    }

    size_t start_index = 0;
    size_t end_index = s.size() - 1;

    // Skip initial whitespace.
    while (start_index < s.size()) {
        if (!isspace(s[start_index])) {
            break;
        }
        start_index++;
    }

    // Skip terminating whitespace.
    while (end_index >= start_index) {
        if (!isspace(s[end_index])) {
            break;
        }
        end_index--;
    }

    // All spaces, no beef.
    if (end_index < start_index) {
        return "";
    }
    // Start_index is the first non-space, end_index is the last one.
    return s.substr(start_index, end_index - start_index + 1);
}

}  // namespace base
}  // namespace android
