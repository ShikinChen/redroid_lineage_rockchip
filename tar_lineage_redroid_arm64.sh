#!/bin/bash
SHELL_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

BRANCH=redroid-lineage-19.1

PRODUCT=$1

if [ ! -n "$PRODUCT" ]; then
    PRODUCT=lineage_redroid_arm64
fi

source $SHELL_PATH/envsetup.sh ${BRANCH}

cd $AOSP_PATH/out/target/product/${PRODUCT}

sudo mount system.img system -o ro
sudo mount vendor.img vendor -o ro

sudo tar --xattrs -I "xz -zT0" -vcf ${SHELL_PATH}/redroid-lineage.tar.xz vendor -C system --exclude="./vendor" .
sudo umount system vendor

sudo chmod 666 ${SHELL_PATH}/redroid-lineage.tar.xz vendor
sudo chmod 777 -R $AOSP_PATH/out
cd -
