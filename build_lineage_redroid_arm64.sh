#!/bin/bash
SHELL_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

if [[ ${1:-} == --19.1 ]]; then
    shift
    exec "$SHELL_PATH/build_aosp.sh" redroid-lineage-19.1 "${1:-lineage_redroid_arm64}"
fi

source_dir="$SHELL_PATH/redroid-lineage-22.2"
if [[ ! -x "$source_dir/repo" || ! -f "$source_dir/build/envsetup.sh" ]]; then
    printf '缺少 LineageOS 22.2 源码，请先运行 ./repo_redroid_lineage-22.2_rk.sh。\n' >&2
    exit 1
fi

bash "$SHELL_PATH/port/lineage-22.2/prepare.sh" "$source_dir" || exit 1
cd "$source_dir" || exit 1
source build/envsetup.sh || exit 1

product=${1:-lineage_redroid_arm64}
if [[ "$product" != *-* ]]; then
    product="$product-bp1a-userdebug"
fi
lunch "$product" &&
    m -j"${REDROID_BUILD_JOBS:-8}" systemimage vendorimage
