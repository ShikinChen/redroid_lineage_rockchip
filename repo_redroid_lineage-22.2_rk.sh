#!/bin/bash
# 同步 LineageOS 22.2 基础源码；redroid/Rockchip 配置仍需移植。
SHELL_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
exec "$SHELL_PATH/repo_redroid_lineage_rk.sh" redroid-lineage-22.2 "$@"
