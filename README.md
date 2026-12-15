# 在 Orange Pi 5 Max 上运行 LineageOS redroid

## LineageOS 22.2（Android 15，RK3588）

编译和打包在 Linux 构建机上完成，Docker 容器运行在 ARM64 开发板上。已有 Mali 版归档可直接从第 2 步开始；已有运行中的容器可跳到第 4 步。

### 1. 同步源码并编译（Linux 构建机）

在项目根目录执行。首次同步需要 Git、Git LFS 和可用的 Android 构建环境。已有源码且只需增量编译时，跳过同步。

```bash
./repo_redroid_lineage-22.2_rk.sh
```

默认产品为 `lineage_redroid_mali-bp1a-userdebug`。本仓库维护 `device/redroid-lineage` 下的设备配置。同步脚本安装 `redroid-22.2-local.xml`，排除上游同名设备项目和旧内核回移项目，避免同步时覆盖本地配置。已有旧工作区首次升级时也请用同步脚本更新清单。

```bash
./build_lineage_redroid_22.2_arm64.sh
```

构建脚本自动应用 RK3588 平台、GPU 初始化和版本号补丁，并从 `hardware/rockchip` 准备 Gralloc 4 源码。生成的 `device/redroid-lineage/mali-gralloc/` 目录由脚本管理。LineageOS 显示版本以 `-redroid` 结尾。

通用入口 `./build_lineage_redroid_arm64.sh` 默认也构建 22.2。并行任务默认 8 个，可用 `REDROID_BUILD_JOBS=4` 调低。成功后，`redroid-lineage-22.2/out/target/product/redroid_arm64/` 下会生成 `system.img` 和 `vendor.img`。

Mali 版使用 `vendor/rockchip/common/gpu/MaliG610/lib` 下的 32 位和 64 位 Android 驱动库，配合源码编译的 Gralloc 4。打包前核对平台和驱动文件。

```bash
out=redroid-lineage-22.2/out/target/product/redroid_arm64
grep -x 'ro.board.platform=rk3588' "$out/vendor/build.prop"
ls "$out"/vendor/{lib,lib64}/{egl/libGLES_mali.so,hw/vulkan.mali.so}
```

确认平台和文件均正确后再打包。脚本通过 `sudo` 只读挂载两个分区，生成 `redroid-lineage-22.2.tar.xz`。

```bash
./tar_lineage_redroid_22.2_arm64.sh
```

### 2. 传输并导入镜像

将示例中的用户名和 `192.168.120.251` 换成开发板的实际账号和局域网地址。在构建机项目根目录上传归档和三个脚本，两个导入脚本需要放在同一目录。

```bash
scp redroid-lineage-22.2.tar.xz \
  build_lineage_redroid_22.2_arm64_image.sh \
  build_lineage_redroid_arm64_image.sh \
  start_redroid-lineage.sh user@192.168.120.251:~/
```

在开发板上执行。宿主机需要 Docker、xz、Binder 和 BinderFS。Mali 硬件渲染还需要与 Android 驱动库兼容的内核驱动及 DMA heap。

```bash
cd ~
ls -l /dev/mali0 /dev/dma_heap/
./build_lineage_redroid_22.2_arm64_image.sh
docker image inspect redroid-lineage:22.2 --format '{{.Os}}/{{.Architecture}}'
```

预期架构为 `linux/arm64`。自定义镜像名时，通用打包和导入脚本都接受 `image=镜像名:标签`。例如 `custom-redroid:15` 对应 `custom-redroid-15.tar.xz`，打包时可用绝对路径 `OUT_DIR` 指向实际的 Android 构建输出目录。

### 3. 启动容器（开发板）

从另一台电脑连接时，将 ADB 绑定到开发板的局域网地址。仅在开发板本机使用 ADB 时，省略 `REDROID_ADB_BIND`，默认监听 `127.0.0.1:5555`。

```bash
REDROID_ADB_BIND=192.168.120.251 ./start_redroid-lineage.sh
docker ps --filter name=redroid-lineage-22.2
```

| 参数 | 默认值 | 用途 |
| --- | --- | --- |
| `REDROID_GPU_MODE` | `auto` | 检测到 `/dev/mali0` 时选择 Mali。设为 `host` 时要求该设备存在，设为 `guest` 时使用软件渲染 |
| `REDROID_IMAGE` | `redroid-lineage:22.2` | 指定已导入的 Docker 镜像 |
| `REDROID_ADB_BIND` | `127.0.0.1` | 指定宿主机监听地址，端口为 5555 |

默认分辨率为 1080 × 1920。脚本将 `~/redroid-lineage-22.2-data` 挂载到 `/data`。若此前使用其他启动脚本，先用 `docker inspect` 核对原容器的数据目录和端口。更换镜像或启动参数时，先停止旧容器，再重新运行启动脚本。脚本使用 `--rm`，容器停止后自动删除，挂载的数据目录保留。

### 4. 连接、投屏与验证（Mac 或 Linux 客户端）

安装 ADB 和 scrcpy 后执行。当前镜像没有 Opus 编码器，scrcpy 5.0.1 已实测可以使用 AAC 同时传输音视频。

```bash
adb connect 192.168.120.251:5555
adb -s 192.168.120.251:5555 shell getprop sys.boot_completed
scrcpy -s 192.168.120.251:5555 --audio-codec=aac
```

等待 `sys.boot_completed` 返回 `1` 后再启动投屏。只需要画面和控制时使用 `scrcpy -s 192.168.120.251:5555 --no-audio`。

```bash
adb -s 192.168.120.251:5555 shell getprop ro.board.platform
adb -s 192.168.120.251:5555 shell dumpsys SurfaceFlinger | grep GLES
```

在 Orange Pi 5 Max 上实测平台为 `rk3588`，硬件渲染输出包含 `GLES: ARM, Mali-G610, OpenGL ES 3.2`。若出现 `SwiftShader`，当前使用软件渲染。Mac 端的 Metal 和 VideoToolbox 日志只能说明客户端使用的渲染与解码方式。

### 5. 常见问题

- **ADB 已连接但黑屏**：执行 `adb -s 192.168.120.251:5555 logcat -b crash -d | tail -100`。若 Gralloc 报 `unexpected 'value' : 0` 且平台属性为空，检查 Mali 产品的 `BoardConfig.mk` 是否设置 `TARGET_BOARD_PLATFORM := rk3588`，修正后重新编译、打包和部署。
- **提示连接互联网但浏览器无法解析域名**：先用 `adb -s 192.168.120.251:5555 shell curl -I https://www.baidu.com/` 测试。若命令行能访问，检查「设置 → 应用 → 浏览器 → WLAN 流量用量 → 允许网络访问」。
- **投屏报 Opus 初始化失败**：使用上面的 AAC 命令。可通过 `scrcpy -s 192.168.120.251:5555 --list-encoders` 查看可用编码器。

## LineageOS 19.1（Android 12.1，历史部署步骤）

以下命令仅适用于旧版。通用编译、打包和启动脚本需要显式传入 `--19.1`。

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
./repo_redroid_lineage_rk.sh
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

```shell
scrcpy -s 192.168.3.125:5555 --no-audio
```
