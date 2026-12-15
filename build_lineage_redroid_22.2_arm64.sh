#!/bin/bash
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd) || exit 1
exec "$script_dir/build_aosp.sh" redroid-lineage-22.2 "$@"
