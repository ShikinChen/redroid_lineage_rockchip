#!/bin/bash
set -euo pipefail
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
archive="$script_dir/redroid-lineage-22.2.tar.xz"
image=redroid-lineage:22.2
if [[ ${1:-} == --19.1 ]]; then
    archive="$script_dir/redroid-lineage.tar.xz"
    image=redroid-lineage
fi
if [[ ${1:-} == --panthor ]]; then
    driver_dir="$script_dir/redroid-lineage-22.2/out/redroid-panthor"
    overlay="$driver_dir/image"
    if [[ -f "$driver_dir/.lock" ]]; then
        exec 9<"$driver_dir/.lock"
        flock -s 9
    fi
    if [[ ! -f "$overlay/Dockerfile" ]]; then
        printf '缺少 Mesa 驱动，请先运行 bash port/lineage-22.2/build-panthor.sh。\n' >&2
        exit 1
    fi
fi

xz -dc -- "$archive" |
    docker image import --platform linux/arm64 \
        --change 'ENTRYPOINT ["/init", "androidboot.hardware=redroid"]' - "$image"

if [[ ${1:-} == --panthor ]]; then
    docker build --platform linux/arm64 -t redroid-lineage:22.2-panthor "$overlay"
fi
printf '镜像归档路径：%s\n' "$archive"
