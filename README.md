# TAB-A05-BA1 device tree (Android 16)

AOSP `android-16.0.0_r2` device tree for the TAB-A05-BA1 (MediaTek MT8365).

| Path | Contents |
|---|---|
| `device/lenovo/a05ba1` | device tree (`lunch aosp_a05ba1-bp2a-userdebug`) |
| `device/mediatek/mt8365-common` | MT8365 common board config, fstab, init rc |

Place both directories at the same paths in an AOSP `android-16.0.0_r2` checkout.

- Kernel: official GKI android16-6.12 (`6.12.97-android16-7`); boot.img is Google's
  image and is not built.
- Vendor patches for `external/v4l2_codec2` and `system/memory/libion` are in
  `device/lenovo/a05ba1/patches/`.
- The recovery AVB key path (`BOARD_AVB_RECOVERY_KEY_PATH`) points outside the tree;
  no private keys are included.
