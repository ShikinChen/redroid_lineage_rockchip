> **LineageOS 22.2 适配状态：基础源码清单可同步，redroid / Rockchip 移植尚未完成。**
> 22.2 清单没有加载 redroid 和 Rockchip 项目，当前不能构建或运行本项目的容器镜像；以下完整编译和部署步骤适用于 19.1。
>
> 在 Linux 构建主机安装 Git LFS、repo 所需依赖后，可执行 `./repo_redroid_lineage-22.2_rk.sh` 同步基础源码到 `redroid-lineage-22.2/`。该脚本接受可选的 manifest 仓库 URL。后续还需要移植 Android 15 的 redroid 设备产品、框架修改和 RK3588 图形及媒体 HAL，并完成构建和真机验证。详见 [22.2 manifest 说明](https://github.com/ShikinChen/redroid_lineage_rockchip_manifest/tree/redroid-lineage-22.2)。

### 基于 lineage-19.1 结合[redroid](https://github.com/redroid-rockchip)和[remote-android](https://github.com/remote-android)进行移植到香橙派 Pi 5 Max,理论上只要是 rk3588 芯片的板子都可以运行

### 开发环境

| 系统         | Ubuntu-22.04.6-LTS                                                                         |
| :----------- | :----------------------------------------------------------------------------------------- |
| android 版本 | [lineage-19.1(android-12.1.0_r22)](https://github.com/LineageOS/android/tree/lineage-19.1) |
| 硬件         | 香橙派 Pi 5 Max                                                                            |

### 配置板子

#### [按照官方的官方工具和用户手册](http://www.orangepi.cn/html/hardWare/computerAndMicrocontrollers/service-and-support/Orange-pi-5.html)烧录[Ubuntu-22.04](https://joshua-riek.github.io/ubuntu-rockchip-download/boards/orangepi-5-max.html)

#### 基本配置

```shell
sudo apt update
sudo apt install -y vim curl htop net-tools lrzsz git
```

#### 配置 ssh 和 ftp(可选)

##### 修改 root 密码

```shell
 sudo passwd root
```

##### 配置 ssh

```shell
sudo apt install -y openssh-server && \
sudo service ssh start
```

##### 配置 ftp

安装 vsftpd

```shell
sudo apt install vsftpd -y
```

配置 ftp

```shell
sudo vim /etc/vsftpd.conf
```

修改为下面配置

```shell
#是否允许本地用户访问
local_enable=YES
#设置本地用户所上传文件的默认权限掩码值（反掩码）
local_umask=022
write_enable=YES
```

启动服务

```shell
sudo systemctl start vsftpd
```

### 在电脑端编译板子 Linux 内核

#### 安装 docker

```shell
curl -fsSL https://get.docker.com | bash
```

免去使用 root 权限使用 docker

```shell
sudo groupadd docker
sudo usermod -aG docker $USER
```

在 linux_config 目录下,构建编译使用的 docker 镜像

```shell
cd linux_config
./build_image.sh
```

#### 拉取内核源码

```shell
git clone https://github.com/Joshua-Riek/ubuntu-rockchip
cd ubuntu-rockchip
mkdir build/&&cd build
git clone https://github.com/Joshua-Riek/linux-rockchip -b jammy
```

把在 ubuntu-rockchip/scripts/build-kernel.sh 把下面注释,以免重新下载内核源码

```shell
if ! git -C linux-rockchip pull; then
    git clone --progress -b "${KERNEL_BRANCH}" "${KERNEL_REPO}" linux-rockchip --depth=2
fi
```

```shell
git checkout "${KERNEL_BRANCH}"
```

初始化内核配置

```shell
cd ../..
./init_linux.sh

```

#### 在 docker 容器进行编译

启动容器

```shell
./ubuntu_rockchip_build.sh
```

进行编译

```shell
./build.sh --board=orangepi-5-max --suite=jammy --flavor=desktop --kernel-only
```

会提示是否增加 debug 相关配置,一直按回车就行<br/>

编译完成后将 linux_config/ubuntu-rockchip/build/目录下的 deb 文件上传到板子并且进行安装

```shell
sudo dpkg -i *.deb
sudo reboot
```

如果是已经安装的则从/proc/config.gz 里查看,确定内核是否更新成功

```shell
zcat /proc/config.gz | grep CONFIG_MAC80211_HWSIM
```

### 在电脑端配置编译环境

```shell
sudo apt install -y git-core gnupg flex bison build-essential zip curl zlib1g-dev libc6-dev-i386 x11proto-core-dev libx11-dev lib32z1-dev libgl1-mesa-dev libxml2-utils xsltproc unzip fontconfig
```

### 脚本授权

```shell
sudo chmod +x ./*.sh
```

### 拉取 android 源码

```shell
./repo_redroid_lineage-19.1_rk.sh
```

### 编译

```shell
./build_lineage_redroid_arm64.sh
```

### 将 system 和 vendor 镜像进行打包 redroid-lineage.tar.xz

```shell
./tar_lineage_redroid_arm64.sh
```

### 在板子进行安装 docker

```shell
curl -fsSL https://get.docker.com | bash
```

免去使用 root 权限使用 docker

```shell
sudo groupadd docker
sudo usermod -aG docker $USER
```

### 将 redroid-lineage.tar.xz build_lineage_redroid_arm64_image.sh 和 start_redroid-lineage.sh 上传到板子

将 redroid-lineage.tar.xz 进行导入镜像

```shell
./build_lineage_redroid_arm64_image.sh
```

运行云 android 容器

```shell
./start_redroid-lineage.sh
```

### 在配置好 adb 的电脑,使用 adb 进行连接,192.168.3.125 是板子 ip,需要改为实际板子的 ip

```shell
adb connect 192.168.3.125:5555
```

### 然后使用 scrcpy 进行远程
