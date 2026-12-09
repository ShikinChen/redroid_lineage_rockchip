#!/bin/bash
SHELL_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

if [[ ${1:-} == --19.1 ]]; then
    shift
    exec "$SHELL_PATH/build_aosp.sh" redroid-lineage-19.1 "${1:-lineage_redroid_arm64}"
fi

source_dir="$SHELL_PATH/redroid-lineage-22.2"
device_dir="$source_dir/device/redroid-lineage"
if [[ ! -x "$source_dir/repo" || ! -f "$source_dir/build/envsetup.sh" ]]; then
    printf '缺少 LineageOS 22.2 源码，请先运行 ./repo_redroid_lineage-22.2_rk.sh。\n' >&2
    exit 1
fi

if [[ ${1:-} == --panthor ]]; then
    set -- lineage_redroid_arm64_panthor
fi
product=${1:-lineage_redroid_arm64_panthor}
if [[ "$product" == lineage_redroid_arm64_panthor || "$product" == lineage_redroid_arm64_panthor-* ]]; then
    driver_dir="$device_dir/prebuilts/panthor"
    if [[ ! -f "$driver_dir/Dockerfile" ]]; then
        bash "$device_dir/build-panthor.sh" || exit 1
    fi
    exec 9>"$driver_dir/.lock" || exit 1
    flock -s 9 || exit 1
fi

bash "$device_dir/prepare.sh" || exit 1
cd "$source_dir" || exit 1
source build/envsetup.sh || exit 1

if [[ "$product" != *-* ]]; then
    product="$product-bp1a-userdebug"
fi
lunch "$product" &&
    m -j"${REDROID_BUILD_JOBS:-8}" systemimage vendorimage
