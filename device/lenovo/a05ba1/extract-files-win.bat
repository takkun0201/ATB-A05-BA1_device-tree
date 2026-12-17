@echo off
REM TAB-A05-BA1 vendor binary extraction (Windows)
REM Usage: Run from Windows Command Prompt with device connected via USB
REM        extract-files-win.bat
REM
REM Files are saved to \\wsl.localhost\Ubuntu\home\takkun0201\a16\vendor\lenovo\a05ba1\proprietary\

set DST=\\wsl.localhost\Ubuntu\home\takkun0201\a16\vendor\lenovo\a05ba1\proprietary

echo === TAB-A05-BA1 Vendor Binary Extraction (Windows) ===
echo Output: %DST%
echo.

adb wait-for-device

echo --- GPU (Mali) ---
mkdir "%DST%\vendor\lib64\egl" 2>nul
mkdir "%DST%\vendor\lib\egl" 2>nul
adb pull /vendor/lib64/egl/libGLES_mali.so "%DST%\vendor\lib64\egl\libGLES_mali.so"
adb pull /vendor/lib/egl/libGLES_mali.so "%DST%\vendor\lib\egl\libGLES_mali.so"

echo --- HWComposer / Gralloc ---
mkdir "%DST%\vendor\lib64\hw" 2>nul
adb pull /vendor/lib64/hw/hwcomposer.mt8365.so "%DST%\vendor\lib64\hw\hwcomposer.mt8365.so"
adb pull /vendor/lib64/hw/gralloc.mt8365.so "%DST%\vendor\lib64\hw\gralloc.mt8365.so"

echo --- Display libs ---
for %%F in (libion_mtk.so libged.so libgralloc_extra.so libdpframework.so) do (
    adb pull /vendor/lib64/%%F "%DST%\vendor\lib64\%%F" 2>nul
    adb pull /vendor/lib/%%F "%DST%\vendor\lib\%%F" 2>nul
)

echo --- Wi-Fi / BT Firmware ---
mkdir "%DST%\vendor\firmware" 2>nul
adb pull /vendor/firmware/WIFI_RAM_CODE_MT7668.bin "%DST%\vendor\firmware\WIFI_RAM_CODE_MT7668.bin"
adb pull /vendor/firmware/mt7668_patch_e2_hdr.bin "%DST%\vendor\firmware\mt7668_patch_e2_hdr.bin"

echo --- Audio ---
adb pull /vendor/lib64/hw/audio.primary.mt8365.so "%DST%\vendor\lib64\hw\audio.primary.mt8365.so"
adb pull /vendor/lib/hw/audio.primary.mt8365.so "%DST%\vendor\lib\hw\audio.primary.mt8365.so" 2>nul

echo --- Sensors ---
adb pull /vendor/lib64/hw/sensors.mt8365.so "%DST%\vendor\lib64\hw\sensors.mt8365.so" 2>nul

echo.
echo === Done ===
echo Files saved to %DST%
dir /s "%DST%\vendor\lib64\egl\"
pause
