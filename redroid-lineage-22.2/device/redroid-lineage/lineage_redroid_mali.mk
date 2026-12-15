$(call inherit-product, device/redroid/redroid_arm64.mk)
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

PRODUCT_NAME := lineage_redroid_mali
PRODUCT_DEVICE := redroid_arm64
PRODUCT_BRAND := LineageOS
PRODUCT_MODEL := LineageOS 22.2 redroid Mali-G610
PRODUCT_PACKAGES += libGLES_mali vulkan.mali libgpudataproducer libdmabufheap.vendor libutilscallstack.vendor
