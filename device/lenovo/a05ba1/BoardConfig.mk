# TAB-A05-BA1 (TB-X306F) BoardConfig
include device/mediatek/mt8365-common/BoardConfigCommon.mk

DEVICE_PATH := device/lenovo/a05ba1

# Kernel — Google GKI android16-6.12 (6.12.97-android16-7). Only used for recovery.img;
# boot.img is Google's own image (PRODUCT_BUILD_BOOT_IMAGE := false in device.mk).
BOARD_KERNEL_BINARIES := kernel
TARGET_PREBUILT_KERNEL := device/lenovo/a05ba1/prebuilt/Image.gz-gki-6.12.97
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_PREBUILT_DTBIMAGE_DIR := $(DEVICE_PATH)/prebuilt/dtb

# Kernel modules
include $(DEVICE_PATH)/kernel_modules.mk

# Display
TARGET_SCREEN_DENSITY := 240

# Recovery (AOSP recovery with fastbootd, separate 64 MiB recovery partition)
TARGET_RECOVERY_FSTAB := device/mediatek/mt8365-common/rootdir/etc/fstab.mt8365
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_USERIMAGES_USE_F2FS := true
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 67108864
BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT := false
BOARD_USES_RECOVERY_AS_BOOT := false
# recovery-only vendor ramdisk fragment (display / touch / keys / USB drivers for recovery,
# plus modules.load.recovery). Taken byte-exact from the vendor_boot on the device
# (vendor_boot_rec8); contents listed in prebuilt/vendor_ramdisk_recovery/CONTENTS.md5.
BOARD_VENDOR_RAMDISK_FRAGMENTS := recovery
BOARD_VENDOR_RAMDISK_FRAGMENT.recovery.PREBUILT := $(DEVICE_PATH)/prebuilt/vendor_ramdisk_recovery/vendor_ramdisk_recovery.cpio.gz
BOARD_VENDOR_RAMDISK_FRAGMENT.recovery.MKBOOTIMG_ARGS := --ramdisk_type RECOVERY
# recovery.img AVB footer: signed with the owner's key. The private key is kept outside
# the source tree (never copy it here).
BOARD_AVB_RECOVERY_KEY_PATH := /home/takkun0201/keys/signing_key.pem
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA2048
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := 0
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1

# SELinux
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor

# HIDL / VINTF
DEVICE_MANIFEST_FILE := $(DEVICE_PATH)/manifest.xml
DEVICE_MANIFEST_FILE += $(DEVICE_PATH)/prebuilt/mali/vintf/manifest/manifest_allocator.xml
DEVICE_MANIFEST_FILE += $(DEVICE_PATH)/prebuilt/mali/vintf/manifest/mapper.arm.xml
DEVICE_MANIFEST_FILE += $(DEVICE_PATH)/prebuilt/lights/android.hardware.lights.xml

# Properties
TARGET_VENDOR_PROP := $(DEVICE_PATH)/vendor.prop

# 64-bit only
TARGET_SUPPORTS_32_BIT_APPS := false
TARGET_SUPPORTS_64_BIT_APPS := true
