#!/bin/bash
SHELL_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

if [[ ${1:-} == --19.1 ]]; then
    shift
    exec "$SHELL_PATH/build_aosp.sh" redroid-lineage-19.1 "${1:-lineage_redroid_arm64}"
fi

exec "$SHELL_PATH/build_lineage_redroid_22.2_arm64.sh" "$@"
