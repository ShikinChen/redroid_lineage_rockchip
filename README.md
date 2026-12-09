## LineageOS 22.2（Android 15）

在 Linux 构建主机上先同步基础源码，再构建 arm64 容器的系统和 vendor 分区。构建入口会补拉固定版本的 redroid 依赖，应用 Android 15 容器补丁，默认选择 `lineage_redroid_arm64_panthor-bp1a-userdebug`，将 Mali-G610 的 Mesa 驱动打入 `vendor.img`。

```sh
./repo_redroid_lineage-22.2_rk.sh
./build_lineage_redroid_arm64.sh
```

第二条命令可直接用于已同步基础源码的工作区。构建并行任务数用 `REDROID_BUILD_JOBS` 设置，默认 8。成功产物位于 `redroid-lineage-22.2/out/target/product/redroid_arm64/`。

```sh
./tar_lineage_redroid_22.2_arm64.sh image=redroid-lineage:22.2
./build_lineage_redroid_22.2_arm64_image.sh image=redroid-lineage:22.2
```

这两个带版本号的脚本固定使用 `redroid-lineage:22.2`。打包成功后会打印 `redroid-lineage-22.2.tar.xz` 的绝对路径，导入脚本读取这个归档来生成 Docker 镜像。

通用入口为 `tar_lineage_redroid_arm64.sh` 和 `build_lineage_redroid_arm64_image.sh`，都接受 `image=镜像名:标签`。例如 `custom-redroid:15` 对应 `custom-redroid-15.tar.xz`，打包脚本默认从 `custom-redroid-15/out/target/product/redroid_arm64/` 读取分区镜像，也可以用 `OUT_DIR` 指向实际构建输出。部署时，将 22.2 导入入口和通用导入脚本放在同一目录。

在支持 Binder 和 BinderFS 的 RK3588 arm64 Linux 宿主导入或加载 `redroid-lineage:22.2` 后，用 `./start_redroid-lineage.sh` 启动容器。默认使用软件渲染，ADB 监听宿主的 `127.0.0.1:5555`。可用 `REDROID_ADB_BIND` 指定监听地址。

Mali-G610 硬件渲染需要宿主提供由 Panthor 驱动的 `/dev/dri/renderD*`。22.2 manifest 的 `rk3588-mali` 组包含固定版本的 Android 15 Mesa、libdrm 和 Rockchip Linux 5.10 的 Panthor 回移源码。回移源码位于 `kernel/rockchip/panthor-linux5.10`，供单独移植到宿主内核使用。当前使用 `/dev/mali0` 的主机需要先换用匹配的 Panthor 内核及固件。

产品配置、Redroid 补丁和驱动构建脚本位于 Android 源码树的 `device/redroid-lineage/`。驱动构建需要 Android NDK（含 API 35）、Meson、Ninja、pkg-config、patchelf，以及 Mesa 所需的 Python Mako、Flex、Bison 和 glslangValidator。

同步后的源码树可直接用 Android 构建命令。首次使用时，在源码树中生成 Mesa 预编译库：

```sh
cd redroid-lineage-22.2
bash device/redroid-lineage/prepare.sh
ANDROID_NDK_HOME=/path/to/android-ndk bash device/redroid-lineage/build-panthor.sh
source build/envsetup.sh
lunch lineage_redroid_arm64_panthor-bp1a-userdebug
m -j8 systemimage vendorimage
```

后续可直接运行 `m`。驱动库生成在 `device/redroid-lineage/prebuilts/panthor/`，清理 `out/` 后仍可复用。更新 Mesa 源码或工具链时重新运行驱动构建脚本。需要构建普通产品时，选择 `lineage_redroid_arm64-bp1a-userdebug`。

也可以在项目根目录从已有的普通容器归档构建带驱动的独立 Docker 镜像：

```sh
ANDROID_NDK_HOME=/path/to/android-ndk bash redroid-lineage-22.2/device/redroid-lineage/build-panthor.sh
./build_lineage_redroid_22.2_arm64_image.sh
docker build --platform linux/arm64 -t redroid-lineage:22.2-panthor redroid-lineage-22.2/device/redroid-lineage/prebuilts/panthor
REDROID_IMAGE=redroid-lineage:22.2-panthor REDROID_GPU_MODE=auto ./start_redroid-lineage.sh
```

使用 `auto` 时，容器在找到受支持的 render node 后才启用硬件渲染。容器启动和 GPU 渲染仍需 RK3588 真机验证，Rockchip MPP 硬件编解码 HAL 仍待移植。

19.1 的构建、打包和启动入口可显式传入 `--19.1`。以下为 19.1 的宿主配置和历史部署步骤。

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
./build_lineage_redroid_arm64.sh --19.1
```

### 将 system 和 vendor 镜像进行打包 redroid-lineage.tar.xz

```shell
./tar_lineage_redroid_arm64.sh --19.1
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

### 将 redroid-lineage.tar.xz 和 start_redroid-lineage.sh 上传到板子

将 redroid-lineage.tar.xz 进行导入镜像

```shell
xz -dc -- redroid-lineage.tar.xz |
    docker image import --platform linux/arm64 \
        --change 'ENTRYPOINT ["/init", "androidboot.hardware=redroid"]' - redroid-lineage
```

运行云 android 容器

```shell
./start_redroid-lineage.sh --19.1
```

### 在配置好 adb 的电脑,使用 adb 进行连接,192.168.3.125 是板子 ip,需要改为实际板子的 ip

```shell
adb connect 192.168.3.125:5555
```

### 然后使用 scrcpy 进行远程
