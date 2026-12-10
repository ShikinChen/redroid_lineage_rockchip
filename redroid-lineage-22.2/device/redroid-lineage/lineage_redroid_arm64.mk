$(call inherit-product, device/redroid/redroid_arm64.mk)
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

PRODUCT_NAME := lineage_redroid_arm64
PRODUCT_DEVICE := redroid_arm64
PRODUCT_BRAND := LineageOS
PRODUCT_MODEL := LineageOS 22.2 redroid arm64 Panthor

PRODUCT_PACKAGES += \
    libdrm \
    redroid_panthor_glapi \
    redroid_panthor_gallium \
    redroid_panthor_gbm \
    redroid_panthor_gbm_dri
