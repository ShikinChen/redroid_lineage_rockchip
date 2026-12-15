#!/bin/bash
set -euo pipefail

device_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source_dir=$(cd "$device_dir/../.." && pwd)
exec 9>"$source_dir/.repo/redroid-22.2-prepare.lock"
flock 9
bash "$device_dir/apply-patches.sh" "$source_dir"
python3 "$device_dir/prepare-gralloc.py"
