#!/bin/bash
set -euo pipefail
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
if (( $# > 1 )); then
    printf '用法：%s [image=镜像名[:标签]]\n' "${0##*/}" >&2
    exit 2
fi
image=${1:-redroid-lineage:22.2}
case "$image" in
    --19.1) image=redroid-lineage ;;
    *) image=${image#image=} ;;
esac
image_name=${image##*/}
if [[ ! "$image_name" =~ ^[a-z0-9]+([._-]+[a-z0-9]+)*(:[a-zA-Z0-9_][a-zA-Z0-9_.-]*)?$ ]]; then
    printf '无效的镜像名：%s\n' "$image" >&2
    exit 2
fi
archive_name=${image_name%:latest}
archive="$script_dir/${archive_name/:/-}.tar.xz"
if [[ ! -f "$archive" || ! -r "$archive" ]]; then
    printf '找不到可读的镜像归档：%s\n' "$archive" >&2
    exit 1
fi

xz -dc -- "$archive" |
    docker image import --platform linux/arm64 \
        --change 'ENTRYPOINT ["/init", "androidboot.hardware=redroid"]' - "$image"

printf '镜像归档路径：%s\n' "$archive"
