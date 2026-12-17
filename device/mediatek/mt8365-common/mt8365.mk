# MT8365 common device makefile

# Installs gsi keys into ramdisk, required for GKI boot
$(call inherit-product, $(SRC_TARGET_DIR)/product/developer_gsi_keys.mk)

# Dynamic partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# Fastboot HAL
PRODUCT_PACKAGES += \
    fastbootd

# Audio
PRODUCT_PACKAGES += \
    android.hardware.audio.service \
    android.hardware.audio@7.0-impl \
    android.hardware.audio.effect@7.0-impl \
    audio.usb.default \
    audio.r_submix.default

# Audio HAL prebuilt deps (audio.primary.a05ba / libaudiohalcm)
PRODUCT_PACKAGES += \
    libtinyalsav2 \
    libtinycompress \
    libaudioutils \
    libsysutils \
    libexpat \
    libhardware

PRODUCT_COPY_FILES += \
    frameworks/av/services/audiopolicy/config/r_submix_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/r_submix_audio_policy_configuration.xml \
    frameworks/av/services/audiopolicy/config/usb_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/usb_audio_policy_configuration.xml \
    frameworks/av/services/audiopolicy/config/default_volume_tables.xml:$(TARGET_COPY_OUT_VENDOR)/etc/default_volume_tables.xml

# Display / GPU — Mali kbase + drm_hwcomposer
PRODUCT_PACKAGES += \
    android.hardware.composer.hwc3-service.drm \
    libdrm

PRODUCT_PROPERTY_OVERRIDES += \
    ro.hardware.egl=mali \
    ro.hardware.vulkan=mali \
    ro.hardware.hwcomposer=drm \
    vendor.hwc.drm.device=/dev/dri/card0 \
    ro.opengles.version=196610

# Gatekeeper (AIDL software)
PRODUCT_PACKAGES += \
    com.android.hardware.gatekeeper.nonsecure

# Health
PRODUCT_PACKAGES += \
    android.hardware.health-service.example \
    android.hardware.health.storage-service.default

# KeyMint (AOSP software)
PRODUCT_PACKAGES += \
    android.hardware.security.keymint-service

# Codec2 V4L2 HAL (HIDL media.c2@1.2; mtk-vcodec dec /dev/video0, enc /dev/video1)
# Installs its own rc, VINTF fragment and the default seccomp policy.
PRODUCT_SOONG_NAMESPACES += external/v4l2_codec2
PRODUCT_PACKAGES += \
    android.hardware.media.c2@1.2-service-v4l2 \
    libc2plugin_store

# Same values as the A14 device (concurrent instances must match media_codecs_c2.xml)
PRODUCT_PROPERTY_OVERRIDES += \
    ro.vendor.v4l2_codec2.decode_concurrent_instances=1 \
    ro.vendor.v4l2_codec2.encode_concurrent_instances=1 \
    debug.stagefright.c2-poolmask=0xf50000 \
    debug.stagefright.c2inputsurface=-1

# Power
PRODUCT_PACKAGES += \
    android.hardware.power-service.example

# Sensors
PRODUCT_PACKAGES += \
    android.hardware.sensors-service.multihal \
    android.hardware.sensors@1.0 \
    android.hardware.sensors@2.0 \
    android.hardware.sensors@2.1 \
    android.hardware.sensors@2.0-ScopedWakelock \
    libfmq \
    libpower

# USB
PRODUCT_PACKAGES += \
    android.hardware.usb-service.example

# Wi-Fi (MediaTek connsys: wmt_drv + wlan_drv_gen4m)
PRODUCT_PACKAGES += \
    android.hardware.wifi-service \
    wpa_supplicant \
    hostapd

# Rootdir
PRODUCT_COPY_FILES += \
    device/mediatek/mt8365-common/rootdir/etc/fstab.mt8365:$(TARGET_COPY_OUT_VENDOR)/etc/fstab.mt8365 \
    device/mediatek/mt8365-common/rootdir/etc/fstab.mt8365:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.mt8365

PRODUCT_COPY_FILES += \
    device/mediatek/mt8365-common/rootdir/etc/init/init.mt8168.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hw/init.mt8168.rc \
    device/mediatek/mt8365-common/rootdir/etc/init/init.mt8168.usb.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/hw/init.mt8168.usb.rc

# Permissions
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.wifi.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.xml \
    frameworks/native/data/etc/android.hardware.wifi.direct.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.wifi.direct.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.jazzhand.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.touchscreen.multitouch.jazzhand.xml \
    frameworks/native/data/etc/android.hardware.usb.host.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.host.xml \
    frameworks/native/data/etc/android.hardware.usb.accessory.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.usb.accessory.xml \
    frameworks/native/data/etc/android.hardware.sensor.accelerometer.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.accelerometer.xml \
    frameworks/native/data/etc/android.hardware.sensor.gyroscope.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.sensor.gyroscope.xml \
    frameworks/native/data/etc/android.software.vulkan.deqp.level-2024-03-01.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.vulkan.deqp.level.xml \
    frameworks/native/data/etc/android.hardware.opengles.aep.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.opengles.aep.xml \
    frameworks/native/data/etc/android.software.opengles.deqp.level-2024-03-01.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.software.opengles.deqp.level.xml \
    frameworks/native/data/etc/android.hardware.camera.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.camera.xml \
    device/lenovo/a05ba1/permissions/tablet_core_hardware.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/tablet_core_hardware.xml

# Shipping API level
PRODUCT_SHIPPING_API_LEVEL := 34

# Disable kernel VINTF enforcement for custom kernel
PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false
