# AOSP product configuration for TAB-A05-BA1

$(call inherit-product, device/lenovo/a05ba1/locale.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base.mk)

$(call inherit-product, device/lenovo/a05ba1/device.mk)

# Device identity (same display values as the A14 device)
PRODUCT_NAME := aosp_a05ba1
PRODUCT_DEVICE := a05ba1
PRODUCT_BRAND := Android
PRODUCT_MODEL := TAB-A05-BA1
PRODUCT_MANUFACTURER := mediatek

# ro.build.characteristics=tablet
PRODUCT_CHARACTERISTICS := tablet

# Default system language: Japanese (ja_JP first via locale.mk; all languages kept)
PRODUCT_PRODUCT_PROPERTIES += ro.product.locale=ja-JP
