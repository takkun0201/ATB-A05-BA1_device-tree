#!/bin/bash
# TAB-A05-BA1 Android 16 ビルドヘルパー
# 使い方: source device/lenovo/a05ba1/setup_build.sh

set -e
TOPDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
cd "$TOPDIR"

echo "=== TAB-A05-BA1 (MT8365) Android 16 Build ==="
echo ""

# 1) プリビルトカーネルの確認
PREBUILT_DIR="device/lenovo/a05ba1/prebuilt"
if [ ! -f "$PREBUILT_DIR/Image.gz" ]; then
    echo "⚠  プリビルトカーネルが未配置です"
    echo "   以下を配置してください:"
    echo "   - $PREBUILT_DIR/Image.gz        (6.12 GKI カーネルイメージ)"
    echo "   - $PREBUILT_DIR/dtb/*.dtb       (デバイスツリーブロブ)"
    echo "   - $PREBUILT_DIR/dtbo.img        (DTBOイメージ)"
    echo ""
    echo "   ブランチ: takkun0201/ctxz-android14 a05ba-6.12-gki"
    echo ""
fi

# 2) ベンダーバイナリの確認
VENDOR_DIR="vendor/lenovo/a05ba1"
if [ ! -d "$VENDOR_DIR" ]; then
    echo "⚠  ベンダーバイナリが未配置です"
    echo "   BayLibre Rita BSP (mtk-android-14) から以下を抽出:"
    echo "   - $VENDOR_DIR/proprietary/vendor/lib64/egl/   (Mali GPU libs)"
    echo "   - $VENDOR_DIR/proprietary/vendor/lib64/hw/    (HWComposer, gralloc)"
    echo "   - $VENDOR_DIR/proprietary/vendor/firmware/     (Wi-Fi/BT firmware)"
    echo ""
fi

# 3) ビルド環境セットアップ
echo ">>> envsetup.sh 読み込み中..."
source build/envsetup.sh

echo ">>> lunch aosp_a05ba1-bp2a-userdebug"
lunch aosp_a05ba1-bp2a-userdebug

echo ""
echo "=== セットアップ完了 ==="
echo "ビルド開始: make -j$(nproc)"
echo "または:     m -j$(nproc)"
