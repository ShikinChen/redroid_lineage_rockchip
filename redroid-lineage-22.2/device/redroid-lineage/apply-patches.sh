#!/bin/bash
set -euo pipefail

port_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
source_dir=$1
patch_dir="$source_dir/tools/redroid-patches/android-15.0.0_r36"
if [[ ! -d "$patch_dir" ]]; then
    printf '缺少 Android 15 的 redroid 补丁目录：%s\n' "$patch_dir" >&2
    exit 1
fi
temp_dir=$(mktemp -d)
trap 'find "$temp_dir" -maxdepth 1 -type f -delete; rmdir "$temp_dir"' EXIT

declare -a projects=()
declare -a changes=()
while IFS= read -r -d '' project; do
    if [[ ! -e "$source_dir/$project/.git" ]]; then
        printf '缺少补丁对应的源码项目：%s\n' "$project" >&2
        exit 1
    fi

    patch_number=${#projects[@]}
    project_dir="$source_dir/$project"
    index_file="$temp_dir/index-$patch_number"
    change_file="$temp_dir/changes-$patch_number.patch"
    GIT_INDEX_FILE="$index_file" git -C "$project_dir" read-tree HEAD

    case "$project" in
        vendor/redroid) patches=("$port_dir/mali-gpu.patch") ;;
        device/redroid) patches=("$port_dir/mali-gralloc.patch") ;;
        vendor/lineage) patches=("$port_dir/redroid-version.patch") ;;
        *) patches=("$patch_dir/$project"/*.patch) ;;
    esac
    for patch in "${patches[@]}"; do
        if [[ "$project" == packages/modules/Connectivity && "${patch##*/}" == 0001-fix-booting.patch ]]; then
            patch="$port_dir/connectivity-boot.patch"
        fi
        if ! GIT_INDEX_FILE="$index_file" git -C "$project_dir" apply --cached "$patch"; then
            printf '补丁与当前源码提交不匹配：%s / %s\n' "$project" "${patch##*/}" >&2
            exit 1
        fi
    done
    GIT_INDEX_FILE="$index_file" git -C "$project_dir" diff --cached --binary > "$change_file"

    if git -C "$project_dir" apply --reverse --check "$change_file" 2>/dev/null; then
        continue
    fi
    git -C "$project_dir" apply --check "$change_file"
    projects+=("$project")
    changes+=("$change_file")
done < <({
    cd "$patch_dir"
    find . -type f -name '*.patch' -printf '%h\0' | sed -z 's#^\./##'
    printf '%s\0' device/redroid vendor/redroid vendor/lineage
} | sort -zu)

for index in "${!projects[@]}"; do
    git -C "$source_dir/${projects[$index]}" apply "${changes[$index]}"
done
