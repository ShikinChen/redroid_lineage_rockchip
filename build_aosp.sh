#!/bin/bash
SHELL_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

BRANCH=$1
AOSP_PATH=$SHELL_PATH/$BRANCH
if [ ! -n "$BRANCH" ]; then
    AOSP_PATH=$SHELL_PATH
fi

if [[ "$BRANCH" == redroid-lineage-22.2 ]]; then
    DEVICE_PATH="$AOSP_PATH/device/redroid-lineage"
    if [[ ! -x "$AOSP_PATH/repo" || ! -f "$AOSP_PATH/build/envsetup.sh" ]]; then
        printf '缺少 LineageOS 22.2 源码，请先运行 ./repo_redroid_lineage-22.2_rk.sh。\n' >&2
        exit 1
    fi
    if [[ ! -f "$DEVICE_PATH/prepare.sh" ]]; then
        printf '缺少 LineageOS 22.2 的 Redroid 设备配置脚本：%s\n' "$DEVICE_PATH/prepare.sh" >&2
        exit 1
    fi

    PRODUCT=${2:-lineage_redroid_mali}
    PRODUCT=${PRODUCT/#lineage_redroid_arm64/lineage_redroid_mali}
    case "$PRODUCT" in
        *-*-*) ;;
        *-*) PRODUCT="${PRODUCT%%-*}-bp1a-${PRODUCT#*-}" ;;
        *) PRODUCT="$PRODUCT-bp1a-${3:-userdebug}" ;;
    esac

    cd "$AOSP_PATH" || exit 1
    bash "$DEVICE_PATH/prepare.sh" "$PRODUCT" || exit 1
    source build/envsetup.sh || exit 1
    lunch "$PRODUCT" && m -j"${REDROID_BUILD_JOBS:-8}" systemimage vendorimage
    exit $?
fi

PRODUCT=$2
if [ ! -n "$PRODUCT" ]; then
    PRODUCT=redroid_arm64
fi

TAG=$3
if [ ! -n "$TAG" ]; then
    TAG=eng
fi

DIR_PATH=$AOSP_PATH/device/google_dev/blueline_dev/security/adb

cd "$AOSP_PATH" || exit 1

source "$SHELL_PATH/envsetup.sh" "$BRANCH" || exit 1

if [[ "${PRODUCT}" =~ (_x86_64|_x64) ]]; then
    breakfast ${PRODUCT} ${TAG}
    $ANDROID_BUILD_TOP/development/vndk/tools/header-checker/utils/create_reference_dumps.py -l libbinder -products aosp_x86_64
    mka -j${JOB}
else
    if [[ "$PRODUCT" != *"-eng"* && "$PRODUCT" != *"-userdebug"* ]]; then
        PRODUCT=${PRODUCT}-${TAG}
    fi

    cd "$AOSP_PATH" && lunch ${PRODUCT} &&
        make update-api -j${JOB} &&
        make -j${JOB}
fi
