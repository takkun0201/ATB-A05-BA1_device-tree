# TAB-A05-BA1 device makefile
$(call inherit-product, device/mediatek/mt8365-common/mt8365.mk)

# Dalvik heap (4GB RAM). Android 16 has no *-hwui-memory.mk anymore.
$(call inherit-product, frameworks/native/build/phone-xhdpi-4096-dalvik-heap.mk)

# Touch panel IDC (NVT touch screen / pen)
PRODUCT_COPY_FILES += \
    device/lenovo/a05ba1/idc/NVTCapacitiveTouchScreen.idc:$(TARGET_COPY_OUT_VENDOR)/usr/idc/NVTCapacitiveTouchScreen.idc \
    device/lenovo/a05ba1/idc/NVTCapacitivePen.idc:$(TARGET_COPY_OUT_VENDOR)/usr/idc/NVTCapacitivePen.idc

# OEM unlock / FRP (frp is labelled frp_block_device; owner set in init.mt8168.rc)
PRODUCT_VENDOR_PROPERTIES += \
    ro.oem_unlock_supported=1 \
    ro.frp.pst=/dev/block/by-name/frp

# Vendor blobs
$(call inherit-product-if-exists, vendor/lenovo/a05ba1/a05ba1-vendor.mk)

# Stock MediaTek camera HAL (HIDL camera.provider@2.4)
$(call inherit-product, device/lenovo/a05ba1/camera.mk)

DEVICE_PATH := device/lenovo/a05ba1

# Kernel: Google GKI android16-6.12 (6.12.97-android16-7). boot.img is Google's signed
# boot-gz.img, flashed as-is, so the build must not make (or re-footer) its own.
PRODUCT_BUILD_BOOT_IMAGE := false
# recovery.img (AOSP recovery + fastbootd) is built with the GKI kernel below
PRODUCT_BUILD_RECOVERY_IMAGE := true
PRODUCT_COPY_FILES += device/lenovo/a05ba1/prebuilt/Image.gz-gki-6.12.97:kernel

# fastbootd in recovery (fastbootd itself is in mt8365.mk)
PRODUCT_PACKAGES += android.hardware.fastboot-service.example_recovery
PRODUCT_PROPERTY_OVERRIDES += ro.fastbootd.available=true

# recovery: USB via configfs (adb / fastbootd). recovery imports /init.recovery.${ro.hardware}.rc;
# LK passes mt8168, the recovery cmdline has mt8365, so install both names.
PRODUCT_COPY_FILES += \
    device/lenovo/a05ba1/recovery/init.recovery.a05ba1.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.mt8168.rc \
    device/lenovo/a05ba1/recovery/init.recovery.a05ba1.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.mt8365.rc

# ueventd
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/ueventd.mt8365.rc:$(TARGET_COPY_OUT_VENDOR)/etc/ueventd.rc

# Audio configuration (real device configs from a14vendor)
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/prebuilt/audio/audio.a05ba.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio.a05ba.xml \
    $(DEVICE_PATH)/prebuilt/audio/audio.a05ba.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio.a05ba1.xml \
    $(DEVICE_PATH)/prebuilt/audio/audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_configuration.xml \
    $(DEVICE_PATH)/prebuilt/audio/audio_effects.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_effects.xml \
    $(DEVICE_PATH)/prebuilt/audio/audio_policy_volumes.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_volumes.xml

# Mali gralloc capabilities (allocator-service aborts without it)
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/prebuilt/mali/gralloc/capabilities.xml:$(TARGET_COPY_OUT_VENDOR)/etc/gralloc/capabilities.xml

# Media profiles (A14 device)
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/prebuilt/camera/etc/media_profiles_V1_0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_profiles_V1_0.xml \
    $(DEVICE_PATH)/prebuilt/media/media_codecs_c2.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs_c2.xml \
    $(DEVICE_PATH)/prebuilt/media/media_codecs.xml:$(TARGET_COPY_OUT_VENDOR)/etc/media_codecs.xml \
    $(DEVICE_PATH)/prebuilt/media/seccomp_policy/android.hardware.media.c2-extended-seccomp_policy:$(TARGET_COPY_OUT_VENDOR)/etc/seccomp_policy/android.hardware.media.c2-extended-seccomp_policy

# Vulkan (Mali-G52: Vulkan 1.1, level 1) / screen orientation features, as on A14
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.vulkan.level-1.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.vulkan.level.xml \
    frameworks/native/data/etc/android.hardware.vulkan.version-1_1.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.vulkan.version.xml \
    frameworks/native/data/etc/android.hardware.vulkan.compute-0.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.vulkan.compute.xml \
    frameworks/native/data/etc/android.hardware.screen.landscape.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.screen.landscape.xml \
    frameworks/native/data/etc/android.hardware.screen.portrait.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.screen.portrait.xml

# Sensors multihal sub-HAL config
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/prebuilt/sensors/hals.conf:$(TARGET_COPY_OUT_VENDOR)/etc/sensors/hals.conf

# Keylayout
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/keylayout/mtk-kpd.kl:$(TARGET_COPY_OUT_VENDOR)/usr/keylayout/mtk-kpd.kl \
    $(DEVICE_PATH)/keylayout/mtk-tpd.kl:$(TARGET_COPY_OUT_VENDOR)/usr/keylayout/mtk-tpd.kl

# --- Mali GPU prebuilt (ELF installed by prebuilt/Android.bp) ---
PRODUCT_PACKAGES += \
    libGLES_mali \
    vulkan.mali \
    mapper.arm \
    android.hardware.graphics.allocator-V2-arm \
    arm.graphics-V5-ndk \
    android.hardware.graphics.allocator-service \
    gralloc.default

PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/prebuilt/mali/android.hardware.graphics.allocator-V2-service.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/android.hardware.graphics.allocator-V2-service.rc

# --- Wi-Fi config (non-ELF files via PRODUCT_COPY_FILES) ---
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/prebuilt/wifi/wpa_supplicant.conf:$(TARGET_COPY_OUT_VENDOR)/etc/wifi/wpa_supplicant.conf \
    $(DEVICE_PATH)/prebuilt/wifi/wpa_supplicant_overlay.conf:$(TARGET_COPY_OUT_VENDOR)/etc/wifi/wpa_supplicant_overlay.conf

# --- Wi-Fi / Media prebuilt packages (installed by Android.bp) ---
PRODUCT_PACKAGES += \
    libwifi-hal \
    wmt_launcher \
    a05_radio_init \
    vpud.mt8365 \
    mdpd \
    libmdpd \
    libmdpdposix \
    libmdp.mt8365 \
    libvpud_vcodec \
    libvcodecdrv \
    libvcodec_utility \
    libvpud_mmapfix \
    audio.primary.a05ba \
    libaudiohalcm \
    sensors.a05ba \
    android.hardware.lights-service \
    android.hardware.light-V1-ndk

PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/prebuilt/lights/android.hardware.lights.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/android.hardware.lights.rc

# --- Connsys / Wi-Fi / BT / FM firmware ---
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/prebuilt/firmware/WIFI_RAM_CODE_soc1_0_1a_1.bin:$(TARGET_COPY_OUT_VENDOR)/firmware/WIFI_RAM_CODE_soc1_0_1a_1.bin \
    $(DEVICE_PATH)/prebuilt/firmware/WMT_SOC.cfg:$(TARGET_COPY_OUT_VENDOR)/firmware/WMT_SOC.cfg \
    $(DEVICE_PATH)/prebuilt/firmware/WMT_STEP.cfg:$(TARGET_COPY_OUT_VENDOR)/firmware/WMT_STEP.cfg \
    $(DEVICE_PATH)/prebuilt/firmware/fm_cust.cfg:$(TARGET_COPY_OUT_VENDOR)/firmware/fm_cust.cfg \
    $(DEVICE_PATH)/prebuilt/firmware/mt6631_fm_v1_coeff.bin:$(TARGET_COPY_OUT_VENDOR)/firmware/mt6631_fm_v1_coeff.bin \
    $(DEVICE_PATH)/prebuilt/firmware/mt6631_fm_v1_patch.bin:$(TARGET_COPY_OUT_VENDOR)/firmware/mt6631_fm_v1_patch.bin \
    $(DEVICE_PATH)/prebuilt/firmware/regulatory.db:$(TARGET_COPY_OUT_VENDOR)/firmware/regulatory.db \
    $(DEVICE_PATH)/prebuilt/firmware/regulatory.db.p7s:$(TARGET_COPY_OUT_VENDOR)/firmware/regulatory.db.p7s \
    $(DEVICE_PATH)/prebuilt/firmware/soc1_0_patch_mcu_1a_1_hdr.bin:$(TARGET_COPY_OUT_VENDOR)/firmware/soc1_0_patch_mcu_1a_1_hdr.bin \
    $(DEVICE_PATH)/prebuilt/firmware/soc1_0_ram_bt_1a_1_hdr.bin:$(TARGET_COPY_OUT_VENDOR)/firmware/soc1_0_ram_bt_1a_1_hdr.bin \
    $(DEVICE_PATH)/prebuilt/firmware/soc1_0_ram_mcu_1a_1_hdr.bin:$(TARGET_COPY_OUT_VENDOR)/firmware/soc1_0_ram_mcu_1a_1_hdr.bin \
    $(DEVICE_PATH)/prebuilt/firmware/soc1_0_ram_wifi_1a_1_hdr.bin:$(TARGET_COPY_OUT_VENDOR)/firmware/soc1_0_ram_wifi_1a_1_hdr.bin \
    $(DEVICE_PATH)/prebuilt/firmware/ap1302_ar0430_single_fw.bin:$(TARGET_COPY_OUT_VENDOR)/firmware/ap1302_ar0430_single_fw.bin \
    $(DEVICE_PATH)/prebuilt/firmware/ap1302_ar0830_single_fw.bin:$(TARGET_COPY_OUT_VENDOR)/firmware/ap1302_ar0830_single_fw.bin

# --- Init RC from a14vendor ---
PRODUCT_COPY_FILES += \
    $(DEVICE_PATH)/prebuilt/rc/init.connectivity.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.connectivity.rc \
    $(DEVICE_PATH)/prebuilt/rc/init.wifi.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.wifi.rc \
    $(DEVICE_PATH)/prebuilt/rc/init.vpud.mt8365.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.vpud.mt8365.rc \
    $(DEVICE_PATH)/prebuilt/rc/init.mdpd.mt8365.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.mdpd.mt8365.rc

# AOSP packages needed by Mali gralloc (VNDK removed, explicit deps)
PRODUCT_PACKAGES += \
    android.hardware.graphics.mapper@4.0 \
    android.hardware.graphics.common@1.2 \
    android.hardware.graphics.common-V5-ndk \
    android.hardware.graphics.allocator-V2-ndk \
    libgralloctypes \
    libhidlbase \
    libhidlmemory \
    libdmabufheap \
    libdrm \
    libhardware \
    libsync \
    libion

# Overlay
DEVICE_PACKAGE_OVERLAYS += $(DEVICE_PATH)/overlay

# Gesture navigation by default (config_navBarInteractionMode=2 in the overlay)
PRODUCT_PACKAGES += NavigationBarModeGesturalOverlay

# Properties
PRODUCT_PROPERTY_OVERRIDES += \
    ro.hardware.chipname=mt8365 \
    persist.sys.timezone=Asia/Tokyo

# VINTF kernel requirements off (custom GKI)
PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false
