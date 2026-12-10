# Included by device/redroid-prebuilts/Android.mk for the Panthor product.
redroid_panthor_device_dir := device/redroid-lineage
redroid_panthor_output := $(PRODUCT_OUT)/obj/REDROID_PANTHOR/panthor
redroid_panthor_input := $(redroid_panthor_output)/vendor
redroid_panthor_libraries := $(sort $(foreach module,$(redroid_panthor_modules),$(redroid_panthor_src_$(module))))
redroid_panthor_outputs := $(foreach libdir,lib lib64,$(addprefix $(redroid_panthor_input)/$(libdir)/,$(redroid_panthor_libraries)))
redroid_panthor_primary := $(redroid_panthor_input)/lib/egl/libEGL_mesa.so
redroid_panthor_sources := $(shell find external/mesa3d external/libdrm -name '.*' -prune -o -type f -print)
redroid_panthor_host_path := $(if $(REDROID_MESA_HOST_PATH),$(REDROID_MESA_HOST_PATH),$(HOME)/.local/bin:/usr/local/bin:/usr/bin:/bin)

$(redroid_panthor_primary): PRIVATE_MESA_HOST_PATH := $(redroid_panthor_host_path)
$(redroid_panthor_primary): PRIVATE_NDK_HOME := $(ANDROID_NDK_HOME)
$(redroid_panthor_primary): PRIVATE_MESA_JOBS := $(REDROID_MESA_JOBS)
$(redroid_panthor_primary): PRIVATE_MESA_OUTPUT := $(redroid_panthor_output)
$(redroid_panthor_primary): .KATI_IMPLICIT_OUTPUTS := $(filter-out $(redroid_panthor_primary),$(redroid_panthor_outputs))
$(redroid_panthor_primary): $(redroid_panthor_sources) \
    $(redroid_panthor_device_dir)/prepare.sh $(redroid_panthor_device_dir)/panvk-android-headers.patch \
    $(redroid_panthor_device_dir)/panthor-mesa.mk \
    device/redroid-prebuilts/prebuilts/arm/lib/hw/gralloc.gbm.so \
    device/redroid-prebuilts/prebuilts/arm64/lib/hw/gralloc.gbm.so
	@echo "Mesa Panthor: ARM and arm64"
	PATH="$(PRIVATE_MESA_HOST_PATH)" ANDROID_NDK_HOME="$(PRIVATE_NDK_HOME)" REDROID_MESA_JOBS="$(PRIVATE_MESA_JOBS)" \
	    /bin/bash $(redroid_panthor_device_dir)/prepare.sh --mesa-output "$(PRIVATE_MESA_OUTPUT)"
