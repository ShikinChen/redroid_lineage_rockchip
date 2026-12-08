#!/bin/bash
SHELL_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

BRANCH=$1
AOSP_PATH=$SHELL_PATH/$BRANCH
if [ ! -n "$BRANCH" ]; then
    AOSP_PATH=$SHELL_PATH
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
