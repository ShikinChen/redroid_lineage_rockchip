#!/bin/bash
set -euo pipefail

device_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source_dir=$(cd "$device_dir/../.." && pwd)
mesa_source="$source_dir/external/mesa3d"
mesa_patch="$device_dir/panvk-android-headers.patch"
if [[ ${1:-} != --mesa-output ]]; then
    exec 9>"$source_dir/.repo/redroid-22.2-prepare.lock"
    flock 9
    bash "$device_dir/apply-patches.sh" "$source_dir"
    case "${1:-lineage_redroid_arm64}" in
        lineage_redroid_arm64 | lineage_redroid_arm64-*)
            if ! git -C "$mesa_source" apply --reverse --check "$mesa_patch" 2>/dev/null; then
                git -C "$mesa_source" apply "$mesa_patch"
            fi
            ;;
    esac
    exit 0
fi

out_dir=${OUT_DIR:-out}
[[ "$out_dir" == /* ]] || out_dir="$source_dir/$out_dir"
out_dir=$(realpath -m "$out_dir")
overlay=$(realpath -m "${2:?缺少 Mesa 输出目录}")
if [[ "$overlay" != "$out_dir/"* ]]; then
    printf 'Mesa 输出目录必须位于 %s 下。\n' "$out_dir" >&2
    exit 1
fi
# 每行依次为安装路径和 Meson 构建目录内的相对路径。
mesa_libraries=(
    'egl/libEGL_mesa.so src/egl/libEGL_mesa.so'
    'egl/libGLESv1_CM_mesa.so src/mapi/es1api/libGLESv1_CM.so'
    'egl/libGLESv2_mesa.so src/mapi/es2api/libGLESv2.so'
    'libglapi.so src/mapi/shared-glapi/libglapi.so'
    'libgbm_mesa.so src/gbm/libgbm_mesa.so'
    'gbm/dri_gbm.so src/gbm/backends/dri/dri_gbm.so'
    'libgallium_dri.so src/gallium/targets/dri/libgallium_dri.so'
    'hw/vulkan.panfrost.so src/panfrost/vulkan/libvulkan_panfrost.so'
)

for tool in meson ninja pkg-config patchelf; do
    if ! command -v "$tool" >/dev/null; then
        printf '编译 Panthor Mesa 需要 %s。请安装后重试。\n' "$tool" >&2
        exit 1
    fi
done

ndk_bin="${ANDROID_NDK_HOME:-}/toolchains/llvm/prebuilt/linux-x86_64/bin"
if [[ ! -x "$ndk_bin/aarch64-linux-android35-clang" || ! -x "$ndk_bin/armv7a-linux-androideabi35-clang" ]]; then
    printf '请将 ANDROID_NDK_HOME 指向带 API 35 的 Linux x86_64 Android NDK。\n' >&2
    exit 1
fi

if ! git -C "$mesa_source" apply --reverse --check "$mesa_patch" 2>/dev/null; then
    printf 'Mesa 源码尚未准备，请先运行 bash device/redroid-lineage/prepare.sh。\n' >&2
    exit 1
fi

work_dir="$out_dir/redroid-panthor"
jobs=${REDROID_MESA_JOBS:-4}
pkg_config=$(command -v pkg-config)

mkdir -p "$work_dir"
exec 9>"$work_dir/.lock"
flock 9
mkdir -p "$(dirname "$overlay")"
staging=$(mktemp -d "$(dirname "$overlay")/.panthor.XXXXXX")
cleanup() {
    if [[ -d "$staging/previous" && ! -d "$overlay" ]]; then
        if ! mv -T -- "$staging/previous" "$overlay"; then
            printf '旧 Panthor 驱动保存在：%s\n' "$staging/previous" >&2
            return
        fi
    fi
    rm -rf -- "$staging"
}
trap cleanup EXIT
if [[ -d "$overlay" ]]; then
    cp -a -- "$overlay" "$staging/panthor"
fi

configure() {
    local build_dir=$1 source=$2
    shift 2
    local -a options=()
    if [[ -f "$build_dir/build.ninja" ]]; then
        options=(--reconfigure)
    fi
    meson setup "${options[@]}" "$build_dir" "$source" "$@"
}

build_arch() {
    local arch=$1 cpu_family=$2 cpu=$3 compiler=$4 libdir=$5
    local work="$work_dir/$arch"
    local cross="$work/ndk.ini" prefix="$work/deps" mesa="$work/mesa"
    local destination="$staging/panthor/vendor/$libdir"
    local entry library

    mkdir -p "$work"
    cat > "$cross" <<EOF
[binaries]
ar = '$ndk_bin/llvm-ar'
c = '$ndk_bin/$compiler-clang'
cpp = '$ndk_bin/$compiler-clang++'
strip = '$ndk_bin/llvm-strip'
pkg-config = ['env', 'PKG_CONFIG_LIBDIR=$prefix/lib/pkgconfig', '$pkg_config']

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

    for entry in "${mesa_libraries[@]}"; do
        library="$destination/${entry%% *}"
        install -Dm644 "$mesa/${entry#* }" "$library"
        patchelf --remove-rpath "$library"
    done
    library="$destination/hw/gralloc.gbm.so"
    install -Dm644 "$source_dir/device/redroid-prebuilts/prebuilts/$arch/lib/hw/gralloc.gbm.so" "$library"
    patchelf --replace-needed libgbm.so.1 libgbm_mesa.so "$library"
    patchelf --remove-rpath "$library"
    mkdir -p "$destination/dri"
    ln -sfn ../libgallium_dri.so "$destination/dri/panfrost_dri.so"
    ln -sfn ../libgallium_dri.so "$destination/dri/panthor_dri.so"
    LC_ALL=C grep -aq panthor "$destination/libgallium_dri.so"
}

printf '编译 Panthor Mesa 驱动（arm64 和 ARM）\n'
build_arch aarch64 aarch64 armv8-a aarch64-linux-android35 lib64
build_arch arm arm armv7-a armv7a-linux-androideabi35 lib
if [[ ! -f "$staging/panthor/Dockerfile" ]]; then
    printf 'FROM redroid-lineage:22.2\nCOPY vendor/ /vendor/\n' > "$staging/panthor/Dockerfile"
fi
if [[ -d "$overlay" ]]; then
    mv -T -- "$overlay" "$staging/previous"
fi
mv -T -- "$staging/panthor" "$overlay"
printf 'Panthor Mesa 驱动已生成：%s\n' "$overlay/vendor"
