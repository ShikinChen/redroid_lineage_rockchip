#!/bin/bash
set -euo pipefail

port_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source_dir=$1
cd "$source_dir"
exec 9>.repo/redroid-22.2-prepare.lock
flock 9

local_manifest=.repo/local_manifests/shiki-redroid-22.2.xml
if ! cmp -s "$port_dir/redroid.xml" "$local_manifest"; then
    install -Dm644 "$port_dir/redroid.xml" "$local_manifest"
fi

project_list=$(./repo list -p -g redroid-22.2)
if [[ -z "$project_list" ]]; then
    printf '22.2 redroid 项目清单为空。\n' >&2
    exit 1
fi
missing=()
while IFS= read -r project; do
    if [[ ! -e "$project/.git" ]] || ! git -C "$project" rev-parse --verify --quiet 'HEAD^{commit}' >/dev/null; then
        missing+=("$project")
    fi
done <<< "$project_list"
if (( ${#missing[@]} > 0 )); then
    ./repo sync -c -j "${REDROID_SYNC_JOBS:-4}" --no-manifest-update --no-clone-bundle --no-tags "${missing[@]}"
fi

bash "$port_dir/apply-patches.sh" "$source_dir"
for file in "$port_dir"/product/*.mk; do
    destination="device/redroid-lineage/arm64/${file##*/}"
    if ! cmp -s "$file" "$destination"; then
        install -Dm644 "$file" "$destination"
    fi
done
