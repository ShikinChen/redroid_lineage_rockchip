#!/bin/bash
set -euo pipefail
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
image=redroid-lineage:22.2
case "${1:-}" in
    "$image"|"image=$image") shift ;;
    --19.1|image=*|*:*)
        printf '用法：%s [image=%s] [产品目录]\n' "${0##*/}" "$image" >&2
        exit 2
        ;;
esac
exec "$script_dir/tar_lineage_redroid_arm64.sh" "image=$image" "$@"
