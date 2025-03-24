#!/bin/bash
SHELL_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

BRANCH=redroid-lineage-19.1
AOSP_PATH=$SHELL_PATH/$BRANCH
if [ ! -n "$BRANCH" ]; then
    AOSP_PATH=$SHELL_PATH
fi

#https://wiki.lineageos.org/emulator

PRODUCT=$1

if [ ! -n "$PRODUCT" ]; then
    PRODUCT=lineage_redroid_arm64
fi
cd $SHELL_PATH && ./build_aosp.sh $BRANCH $PRODUCT

cd -
