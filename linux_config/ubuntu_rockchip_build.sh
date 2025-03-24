#! /bin/sh
SHELL_PATH=$(pwd)

UBUNTU_ROCKCHIP=$SHELL_PATH/ubuntu-rockchip

docker run --rm -v "$UBUNTU_ROCKCHIP":/ubuntu-rockchip:cached -it ubuntu_rockchip_build
