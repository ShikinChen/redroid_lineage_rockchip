#!/bin/bash
CURR_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

BRANCH=$1
AOSP_PATH=$CURR_PATH/$BRANCH
if [ ! -n "$BRANCH" ]; then
    AOSP_PATH=$CURR_PATH
fi

if ! cd "$AOSP_PATH" || ! source build/envsetup.sh; then
    return 1 2>/dev/null || exit 1
fi

unset NDK_ROOT
unset SDK_ROOT

ulimit -S -n 2048

export USE_CCACHE=1
# 打开开关，编译时生成CMakeLists.txt
export SOONG_GEN_CMAKEFILES=1
export SOONG_GEN_CMAKEFILES_DEBUG=1
export SOONG_COLLECT_JAVA_DEPS=1
export SOONG_COLLECT_CC_DEPS=1

export TARGET_BOARD_PLATFORM_GPU=mali-G52
export TARGET_RK_GRALLOC_VERSION=4

JOB=$(nproc)
if [[ "$BRANCH" == *-15* || "$BRANCH" == *_15* ]]; then
    JOB=$((JOB / 2))
else
    JOB=$(((JOB * 80 + 99) / 100))
fi

if [ "$JOB" -lt 1 ]; then
    JOB=1
fi

export JOB
