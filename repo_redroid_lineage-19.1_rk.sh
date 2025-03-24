#!/bin/bash
# http://liuwangshu.cn/framework/aosp/4-import-aosp.html
# https://source.android.com/setup/start/build-numbers#source-code-tags-and-builds
# https://grapheneos.org/releases
SHELL_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

BRANCH=redroid-lineage-19.1

cd ${SHELL_PATH} && ./repo_redroid_lineage_rk.sh ${BRANCH}

cd -
