#!/bin/bash
set -euo pipefail

port_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source_dir=$(cd "$port_dir/../../redroid-lineage-22.2" && pwd)
ndk_bin="${ANDROID_NDK_HOME:?请设置 ANDROID_NDK_HOME}/toolchains/llvm/prebuilt/linux-x86_64/bin"
work_dir="$source_dir/out/redroid-panthor"
overlay="$work_dir/image"
mesa_source="$source_dir/external/mesa3d"
patch="$port_dir/panvk-android-headers.patch"
jobs=${REDROID_MESA_JOBS:-4}

command -v meson >/dev/null
command -v ninja >/dev/null
command -v patchelf >/dev/null
if [[ ! -x "$ndk_bin/aarch64-linux-android35-clang" ]]; then
    printf '需要包含 Android API 35 工具链的 Linux x86_64 NDK。\n' >&2
    exit 1
fi
mkdir -p "$work_dir"
exec 9>"$work_dir/.lock"
flock 9
if [[ -f "$overlay/Dockerfile" ]]; then
    unlink "$overlay/Dockerfile"
fi
if ! git -C "$mesa_source" apply --reverse --check "$patch" 2>/dev/null; then
    git -C "$mesa_source" apply "$patch"
fi

configure() {
    local build_dir=$1
    local project_dir=$2
    shift 2
    local options=()
    if [[ -f "$build_dir/build.ninja" ]]; then
        options=(--reconfigure)
    fi
    meson setup "${options[@]}" "$build_dir" "$project_dir" "$@"
}

build_arch() {
    local arch=$1
    local cpu_family=$2
    local cpu=$3
    local compiler=$4
    local libdir=$5
    local work="$work_dir/$arch"
    local cross="$work/ndk.ini"
    local prefix="$work/deps"
    local destination="$overlay/vendor/$libdir"
    local mesa="$work/mesa"
    mkdir -p "$work"
    cat > "$cross" <<EOF
[binaries]
ar = '$ndk_bin/llvm-ar'
c = '$ndk_bin/$compiler-clang'
cpp = '$ndk_bin/$compiler-clang++'
strip = '$ndk_bin/llvm-strip'
pkg-config = ['env', 'PKG_CONFIG_LIBDIR=$prefix/lib/pkgconfig', '/usr/bin/pkg-config']

[host_machine]
system = 'android'
cpu_family = '$cpu_family'
cpu = '$cpu'
endian = 'little'
EOF

    configure "$work/drm" "$source_dir/external/libdrm" --cross-file "$cross" \
        --prefix "$prefix" --libdir lib -Dtests=false -Dinstall-test-programs=false \
        -Dman-pages=disabled -Dintel=disabled -Damdgpu=disabled -Dradeon=disabled \
        -Dnouveau=disabled -Dvmwgfx=disabled -Domap=disabled -Dexynos=disabled \
        -Dfreedreno=disabled -Dtegra=disabled -Detnaviv=disabled -Dvc4=disabled
    ninja -C "$work/drm" -j "$jobs" install

    configure "$mesa" "$mesa_source" --cross-file "$cross" --prefix /vendor --libdir "$libdir" \
        -Dplatforms=android -Dplatform-sdk-version=35 -Dandroid-stub=true \
        -Dgallium-drivers=panfrost -Dvulkan-drivers=panfrost -Dllvm=disabled \
        -Dglx=disabled -Degl=enabled -Dgbm=enabled -Dshared-glapi=enabled \
        -Degl-lib-suffix=_mesa -Dgallium-va=disabled -Dgallium-vdpau=disabled \
        '-Dvideo-codecs=[]' -Dbuildtype=release
    ninja -C "$mesa" -j "$jobs"

    install -Dm644 "$mesa/src/egl/libEGL_mesa.so" "$destination/egl/libEGL_mesa.so"
    install -Dm644 "$mesa/src/mapi/es1api/libGLESv1_CM.so" "$destination/egl/libGLESv1_CM_mesa.so"
    install -Dm644 "$mesa/src/mapi/es2api/libGLESv2.so" "$destination/egl/libGLESv2_mesa.so"
    install -Dm644 "$mesa/src/mapi/shared-glapi/libglapi.so" "$destination/libglapi.so"
    install -Dm644 "$mesa/src/gbm/libgbm_mesa.so" "$destination/libgbm_mesa.so"
    install -Dm644 "$mesa/src/gbm/backends/dri/dri_gbm.so" "$destination/gbm/dri_gbm.so"
    install -Dm644 "$mesa/src/gallium/targets/dri/libgallium_dri.so" "$destination/libgallium_dri.so"
    install -Dm644 "$mesa/src/panfrost/vulkan/libvulkan_panfrost.so" "$destination/hw/vulkan.panfrost.so"
    install -Dm644 "$source_dir/device/redroid-prebuilts/prebuilts/$arch/lib/hw/gralloc.gbm.so" \
        "$destination/hw/gralloc.gbm.so"
    patchelf --replace-needed libgbm.so.1 libgbm_mesa.so "$destination/hw/gralloc.gbm.so"
    while IFS= read -r -d '' library; do
        patchelf --remove-rpath "$library"
    done < <(find "$destination" -type f -name '*.so' -print0)
    mkdir -p "$destination/dri"
    ln -sfn ../libgallium_dri.so "$destination/dri/panfrost_dri.so"
    ln -sfn ../libgallium_dri.so "$destination/dri/panthor_dri.so"
    grep -aq panthor "$destination/libgallium_dri.so"
}

build_arch aarch64 aarch64 armv8-a aarch64-linux-android35 lib64
build_arch arm arm armv7-a armv7a-linux-androideabi35 lib
printf 'FROM redroid-lineage:22.2\nCOPY vendor/ /vendor/\n' > "$overlay/Dockerfile"
printf '%s\n' "$overlay"
