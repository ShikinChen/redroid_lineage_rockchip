#!/bin/bash
set -euo pipefail
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
manifest_url=${1:-https://github.com/ShikinChen/redroid_lineage_rockchip_manifest}
source_dir="$script_dir/redroid-lineage-22.2"

mkdir -p "$source_dir"
cd "$source_dir"
if [[ ! -x repo ]]; then
    launcher=$(mktemp .repo-launcher.XXXXXX)
    trap 'unlink "$launcher"' EXIT
    curl --fail --location --retry 3 https://storage.googleapis.com/git-repo-downloads/repo -o "$launcher"
    chmod +x "$launcher"
    mv -- "$launcher" repo
    trap - EXIT
fi

./repo init -u "$manifest_url" -b redroid-lineage-22.2 --git-lfs --no-clone-bundle

# 本仓库维护设备配置，避免同步时被远端同名项目覆盖。
# 升级旧工作区时解除 repo 创建的 Git 链接，保留设备文件和 Git 元数据。
device_git=device/redroid-lineage/.git
if [[ -L "$device_git" && "$(readlink "$device_git")" == ../../.repo/projects/device/redroid-lineage.git ]]; then
    unlink "$device_git"
fi
if [[ -e "$device_git" || -L "$device_git" ]]; then
    echo "设备目录仍属于独立 Git 工作区，请先检查 $device_git" >&2
    exit 1
fi
install -Dm644 "$script_dir/redroid-22.2-local.xml" .repo/local_manifests/redroid-22.2-local.xml

# 兼容之前已写入中科大镜像地址的本地清单。
config_index=${GIT_CONFIG_COUNT:-0}
for mirror in 'https://mirrors.ustc.edu.cn/aosp/' 'git://mirrors.ustc.edu.cn/aosp/'; do
    export "GIT_CONFIG_KEY_$config_index=url.https://android.googlesource.com/.insteadOf"
    export "GIT_CONFIG_VALUE_$config_index=$mirror"
    config_index=$((config_index + 1))
done
export GIT_CONFIG_COUNT=$config_index

./repo sync -c -j "${REDROID_SYNC_JOBS:-4}" --no-manifest-update --no-clone-bundle --no-tags
./repo forall -g lfs -c git lfs pull
