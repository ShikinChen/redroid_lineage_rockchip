ifeq ($(TARGET_PRODUCT),lineage_redroid_mali)
LOCAL_PATH := vendor/rockchip/common/gpu/MaliG610/lib

include $(CLEAR_VARS)
LOCAL_MODULE := libGLES_mali
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_SUFFIX := .so
LOCAL_VENDOR_MODULE := true
LOCAL_MULTILIB := both
LOCAL_SRC_FILES_arm := arm/libGLES_mali.so
LOCAL_SRC_FILES_arm64 := arm64/libGLES_mali.so
LOCAL_MODULE_RELATIVE_PATH := egl
LOCAL_STRIP_MODULE := false
LOCAL_CHECK_ELF_FILES := false
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := vulkan.mali
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_SUFFIX := .so
LOCAL_VENDOR_MODULE := true
LOCAL_MULTILIB := both
LOCAL_SRC_FILES_arm := arm/vulkan.mali.so
LOCAL_SRC_FILES_arm64 := arm64/vulkan.mali.so
LOCAL_MODULE_RELATIVE_PATH := hw
LOCAL_STRIP_MODULE := false
LOCAL_CHECK_ELF_FILES := false
include $(BUILD_PREBUILT)

include $(CLEAR_VARS)
LOCAL_MODULE := libgpudataproducer
LOCAL_MODULE_CLASS := SHARED_LIBRARIES
LOCAL_MODULE_SUFFIX := .so
LOCAL_VENDOR_MODULE := true
LOCAL_MULTILIB := both
LOCAL_SRC_FILES_arm := arm/libgpudataproducer.so
LOCAL_SRC_FILES_arm64 := arm64/libgpudataproducer.so
LOCAL_STRIP_MODULE := false
LOCAL_CHECK_ELF_FILES := false
include $(BUILD_PREBUILT)
endif
