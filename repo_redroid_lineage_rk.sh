#!/bin/bash
# http://liuwangshu.cn/framework/aosp/4-import-aosp.html
# https://source.android.com/setup/start/build-numbers#source-code-tags-and-builds
# https://grapheneos.org/releases
SHELL_PATH=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

BRANCH=$1

if [ ! -n "$BRANCH" ]; then
    BRANCH=redroid-lineage-19.1
fi

DIR_PATH="$SHELL_PATH/$BRANCH"

if [ ! -d $DIR_PATH ]; then
    mkdir -p $DIR_PATH
fi

MANIFESTS_PATH=$DIR_PATH/.repo/manifests

if [ ! -f "$DIR_PATH/repo" ]; then
    # curl https://mirrors.tuna.tsinghua.edu.cn/git/git-repo -o $DIR_PATH/repo
    curl https://storage.googleapis.com/git-repo-downloads/repo >$DIR_PATH/repo
    chmod +x $DIR_PATH/repo
fi

SED_FILE="_google"

if [[ $(uname) == 'Linux' ]]; then
    SED_FILE=""
fi

sed -i $SED_FILE 's/https:\/\/gerrit.googlesource.com\/git-repo/https:\/\/mirrors.tuna.tsinghua.edu.cn\/git\/git-repo/g' $DIR_PATH/repo

MIRROR_URL=$2
if [ ! -n "$MIRROR_URL" ]; then
    MIRROR_URL=https://github.com/ShikinChen/redroid_lineage_rockchip_manifest
fi

REF=${BRANCH}
cd $DIR_PATH

$DIR_PATH/repo init -u $MIRROR_URL -b ${REF} --git-lfs --no-clone-bundle

cd -

sed -i ${SED_FILE} 's/https:\/\/android.googlesource.com/git:\/\/mirrors.ustc.edu.cn\/aosp/g' $MANIFESTS_PATH/default.xml

JOB=$(nproc)
JOB=$((JOB / 4))
if [ "$JOB" -lt 1 ]; then
    JOB=1
fi

cd $DIR_PATH

$DIR_PATH/repo sync -c -v --force-sync --no-clone-bundle --no-tags -j${JOB}
$DIR_PATH/repo forall -g lfs -c git lfs pull

cd -
