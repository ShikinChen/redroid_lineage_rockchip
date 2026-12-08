#!/bin/bash
set -euo pipefail
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
branch=redroid-lineage-22.2
archive="$script_dir/redroid-lineage-22.2.tar.xz"
if [[ ${1:-} == --19.1 ]]; then
    shift
    branch=redroid-lineage-19.1
    archive="$script_dir/redroid-lineage.tar.xz"
fi

device=${1:-redroid_arm64}
if [[ "$branch" == redroid-lineage-19.1 && $# -eq 0 ]]; then
    device=lineage_redroid_arm64
fi
out_dir=${OUT_DIR:-out}
if [[ "$out_dir" != /* ]]; then
    out_dir="$script_dir/$branch/$out_dir"
fi
image_dir="$out_dir/target/product/$device"
for partition in system vendor; do
    if [[ ! -s "$image_dir/$partition.img" ]]; then
        printf '缺少构建产物：%s\n' "$image_dir/$partition.img" >&2
        exit 1
    fi
done

mount_dir=$(mktemp -d)
archive_temp=
cleanup() {
    for partition in vendor system; do
        if mountpoint -q "$mount_dir/$partition"; then
            sudo umount "$mount_dir/$partition"
        fi
    done
    if [[ -n "$archive_temp" ]]; then
        unlink "$archive_temp"
    fi
    rmdir "$mount_dir"/{system,vendor} "$mount_dir"
}
trap cleanup EXIT
mkdir "$mount_dir"/{system,vendor}
archive_temp=$(mktemp "$archive.XXXXXX")

for partition in system vendor; do
    sudo mount -o loop,ro,noload "$image_dir/$partition.img" "$mount_dir/$partition"
done
sudo tar --numeric-owner --xattrs --xattrs-include='*' --xattrs-exclude='security.selinux' -cf - \
    -C "$mount_dir" vendor --exclude='./vendor' -C "$mount_dir/system" . |
    xz -T"${REDROID_PACK_JOBS:-4}" -c > "$archive_temp"
mv -f -- "$archive_temp" "$archive"
archive_temp=
printf '%s\n' "$archive"
