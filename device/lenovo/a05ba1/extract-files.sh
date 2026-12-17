#!/bin/bash
# TAB-A05-BA1 ベンダーバイナリ抽出スクリプト
# 使い方: adb接続した状態で実行
#   ./device/lenovo/a05ba1/extract-files.sh
#
# または OTA/factory image を展開したディレクトリを指定:
#   ./device/lenovo/a05ba1/extract-files.sh /path/to/extracted/vendor

set -e

DEVICE_DIR="$(cd "$(dirname "$0")" && pwd)"
VENDOR_DIR="$(cd "$DEVICE_DIR/../../.." && pwd)/vendor/lenovo/a05ba1/proprietary"

SRC="$1"

pull_file() {
    local src="$1"
    local dst="$VENDOR_DIR/$1"
    mkdir -p "$(dirname "$dst")"
    if [ -n "$SRC" ]; then
        cp -v "$SRC/$src" "$dst"
    else
        adb pull "/$src" "$dst"
    fi
}

echo "=== TAB-A05-BA1 ベンダーバイナリ抽出 ==="
echo "出力先: $VENDOR_DIR"
echo ""

if [ -z "$SRC" ]; then
    echo "ADB から抽出します..."
    adb wait-for-device
    adb root || true
    sleep 2
else
    echo "ディレクトリから抽出: $SRC"
fi

echo ""
echo "--- GPU (Mali-G52 / Bifrost) ---"
pull_file vendor/lib64/egl/libGLES_mali.so
pull_file vendor/lib/egl/libGLES_mali.so

echo ""
echo "--- HWComposer / Gralloc ---"
pull_file vendor/lib64/hw/hwcomposer.mt8365.so 2>/dev/null || \
pull_file vendor/lib64/hw/hwcomposer.mt8168.so 2>/dev/null || \
  echo "WARN: hwcomposer not found (mt8365/mt8168)"
pull_file vendor/lib64/hw/gralloc.mt8365.so 2>/dev/null || \
pull_file vendor/lib64/hw/gralloc.mt8168.so 2>/dev/null || \
  echo "WARN: gralloc not found"

echo ""
echo "--- Display (libion, libged, etc) ---"
for lib in libion_mtk.so libged.so libgralloc_extra.so libdpframework.so libmtk_dpe.so; do
    pull_file "vendor/lib64/$lib" 2>/dev/null || echo "SKIP: $lib (64-bit)"
    pull_file "vendor/lib/$lib" 2>/dev/null || echo "SKIP: $lib (32-bit)"
done

echo ""
echo "--- Wi-Fi / BT Firmware ---"
for fw in WIFI_RAM_CODE_MT7668.bin mt7668_patch_e2_hdr.bin \
          WIFI_RAM_CODE2_USB_MT7668.bin mt7668_patch_e2_hdr.bin; do
    pull_file "vendor/firmware/$fw" 2>/dev/null || echo "SKIP: $fw"
done

echo ""
echo "--- Audio ---"
pull_file vendor/lib/hw/audio.primary.mt8365.so 2>/dev/null || \
pull_file vendor/lib/hw/audio.primary.mt8168.so 2>/dev/null || \
  echo "WARN: audio.primary not found"
pull_file vendor/lib64/hw/audio.primary.mt8365.so 2>/dev/null || \
pull_file vendor/lib64/hw/audio.primary.mt8168.so 2>/dev/null || \
  echo "SKIP: audio.primary 64-bit"

echo ""
echo "--- Sensor HAL ---"
pull_file vendor/lib64/hw/sensors.mt8365.so 2>/dev/null || \
pull_file vendor/lib64/hw/sensors.mt8168.so 2>/dev/null || \
  echo "SKIP: sensors HAL"

echo ""
echo "=== 抽出完了 ==="
echo "抽出先: $VENDOR_DIR"
ls -la "$VENDOR_DIR/vendor/lib64/egl/" 2>/dev/null
