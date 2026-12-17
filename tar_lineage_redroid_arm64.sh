#!/bin/bash
set -euo pipefail
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
image=redroid-lineage:22.2
case "${1:-}" in
    --19.1)
        image=redroid-lineage
        shift
        ;;
    image=*|*:*)
        image=${1#image=}
        shift
        ;;
esac
image_name=${image##*/}
if [[ ! "$image_name" =~ ^[a-z0-9]+([._-]+[a-z0-9]+)*(:[a-zA-Z0-9_][a-zA-Z0-9_.-]*)?$ ]]; then
    printf '无效的镜像名：%s\n' "$image" >&2
    exit 2
fi
archive_name=${image_name%:latest}
archive_name=${archive_name/:/-}
archive="$script_dir/$archive_name.tar.xz"

branch=$archive_name
default_device=redroid_arm64
if [[ "$archive_name" == redroid-lineage ]]; then
    branch=redroid-lineage-19.1
    default_device=lineage_redroid_arm64
fi
device=${1:-$default_device}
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
