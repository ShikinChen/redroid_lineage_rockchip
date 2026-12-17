#!/bin/bash
set -euo pipefail
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
image=redroid-lineage:22.2
requested_image=${1:-$image}
if (( $# > 1 )) || [[ "${requested_image#image=}" != "$image" ]]; then
    printf '用法：%s [image=%s]\n' "${0##*/}" "$image" >&2
    exit 2
fi
exec "$script_dir/build_lineage_redroid_arm64_image.sh" "image=$image"
