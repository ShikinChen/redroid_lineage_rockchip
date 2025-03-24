#Dockerfile
FROM ubuntu:jammy
LABEL maintainer="shiki"

ENV DEBIAN_FRONTEND=noninteractive
RUN apt update -y
RUN apt install -y tzdata
RUN echo "Asia/Shanghai" > /etc/timezone
RUN rm -f /etc/localtime    
RUN dpkg-reconfigure -f noninteractive tzdata


# Deps
RUN apt install -y build-essential gcc-aarch64-linux-gnu bison
RUN apt install -y qemu-user-static qemu-system-arm
RUN apt install -y qemu-efi u-boot-tools binfmt-support 
RUN apt install -y debootstrap flex libssl-dev bc rsync 
RUN apt install -y kmod cpio xz-utils fakeroot parted
RUN apt install -y udev dosfstools uuid-runtime git-lfs 
RUN apt install -y device-tree-compiler python2 python3
RUN apt install -y python-is-python3 fdisk bc debhelper 
RUN apt install -y python3-pyelftools python3-setuptools
RUN apt install -y python3-distutils python3-pkg-resources 
RUN apt install -y swig libfdt-dev libpython3-dev sudo locales
RUN apt install -y libncurses5-dev libncursesw5-dev pkg-config
RUN apt install -y dwarves libelf-dev

RUN echo 'debconf debconf/frontend select Noninteractive' | sudo debconf-set-selections
SHELL ["/bin/bash", "-c"]


RUN locale-gen en_US.UTF-8
RUN echo 'export LANG="en_US.UTF-8"' >> ~/.bashrc

WORKDIR /

RUN chsh -s /bin/zsh
WORKDIR /ubuntu-rockchip
