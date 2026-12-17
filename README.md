# 在 Orange Pi 5 Max 上运行 LineageOS redroid

## LineageOS 22.2（Android 15，RK3588）

编译和打包在 Linux 构建机上完成，Docker 容器运行在 ARM64 开发板上。已有镜像归档可直接从第 2 步开始；已有运行中的容器可跳到第 4 步。

### 配置板子

#### 烧录 Ubuntu 22.04

使用[官方工具和用户手册](http://www.orangepi.cn/html/hardWare/computerAndMicrocontrollers/service-and-support/Orange-pi-5.html)，为 Orange Pi 5 Max 烧录 [Ubuntu 22.04](https://joshua-riek.github.io/ubuntu-rockchip-download/boards/orangepi-5-max.html)。

#### 基本配置

```shell
sudo apt update
sudo apt install -y vim curl htop net-tools lrzsz git
```

#### 配置 SSH 和 FTP（可选）

后续的 `scp` 上传步骤只需启用 SSH。使用普通用户上传时，可以跳过修改 root 密码和配置 FTP。

##### 修改 root 密码

```shell
sudo passwd root
```

##### 配置 SSH

```shell
sudo apt install -y openssh-server && \
sudo service ssh start
```

##### 配置 FTP

安装 vsftpd

```shell
sudo apt install vsftpd -y
```

配置 FTP

```shell
sudo vim /etc/vsftpd.conf
```

在配置文件中设置以下选项，保留其他配置。

```shell
# 允许本地用户访问
local_enable=YES
# 设置上传文件的默认权限掩码
local_umask=022
write_enable=YES
```

启动服务

```shell
sudo systemctl start vsftpd
```

### 1. 同步源码并编译（Linux 构建机）

在项目根目录执行。首次同步需要 Git、Git LFS 和可用的 Android 构建环境。已有源码且只需增量编译时，跳过同步。

```bash
./repo_redroid_lineage-22.2_rk.sh
```

设备配置由远程清单 `redroid.xml` 指定，`repo sync` 会将 `device_redroid_lineage` 同步到 `redroid-lineage-22.2/device/redroid-lineage/`。本地清单 `redroid-22.2-local.xml` 仅排除旧内核回移项目。

```bash
./build_lineage_redroid_22.2_arm64.sh
```

通用入口 `./build_lineage_redroid_arm64.sh` 默认也构建 22.2。并行任务默认 8 个，可用 `REDROID_BUILD_JOBS=4` 调低。成功后，`redroid-lineage-22.2/out/target/product/redroid_arm64/` 下会生成 `system.img` 和 `vendor.img`。

编译成功后运行打包脚本。脚本通过 `sudo` 只读挂载两个分区，生成 `redroid-lineage-22.2.tar.xz`。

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

在开发板上执行。宿主机需要 Docker、xz、Binder 和 BinderFS。

```bash
cd ~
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
| `REDROID_SETUP_WIZARD` | `0` | 首次启动时，`0` 自动完成设置，`1` 显示 LineageSetupWizard |
| `REDROID_IMAGE` | `redroid-lineage:22.2` | 指定已导入的 Docker 镜像 |
| `REDROID_ADB_BIND` | `127.0.0.1` | 指定宿主机监听地址，端口为 5555 |

使用包含向导开关的新镜像时，默认跳过首次设置，直接进入桌面。若要手动完成首次设置，在使用新数据目录时执行以下命令。

```bash
REDROID_SETUP_WIZARD=1 REDROID_ADB_BIND=192.168.120.251 ./start_redroid-lineage.sh
```

直接使用 Docker 时，在镜像名后添加 `androidboot.redroid_setup_wizard=1`。脚本也接受该参数，优先于环境变量。开关仅影响尚未完成设置的主用户。复用已完成设置的 `/data` 不会重新显示向导。

默认语言为简体中文，分辨率为 1080 × 1920，显示密度为 320 DPI。初始时区为 `Asia/Shanghai`，自动时区开启后可能随网络更新。已有数据保留用户设置。

脚本将 `~/redroid-lineage-22.2-data` 挂载到 `/data`。若此前使用其他启动脚本，先用 `docker inspect` 核对原容器的数据目录和端口。更换镜像或启动参数时，先停止旧容器，再重新运行启动脚本。脚本使用 `--rm`，容器停止后自动删除，挂载的数据目录保留。

### 4. 连接、投屏与验证（Mac 或 Linux 客户端）

安装 ADB 和 scrcpy 后执行。当前镜像没有 Opus 编码器，scrcpy 5.0.1 已实测可以使用 AAC 同时传输音视频。

```bash
(
    serial=192.168.120.251:5555
    adb connect "$serial" || exit 1
    for i in {1..60}; do
        if [ "$(adb -s "$serial" shell getprop sys.boot_completed | tr -d '\r')" = 1 ]; then
            exec scrcpy -s "$serial" --audio-codec=aac
        fi
        sleep 2
    done
    echo "等待 Android 开机超时，请检查 ADB 地址和容器日志。" >&2
    exit 1
)
```

将 `serial` 改为实际映射的地址和端口。ADB 可能在 Android 输入服务就绪前连通，此时启动 scrcpy 可能在 `KeyCharacterMap.load` 报空指针异常。上面的命令会等待 `sys.boot_completed` 返回 `1` 再投屏。只需要画面和控制时，可将 `--audio-codec=aac` 换成 `--no-audio`。

```bash
adb -s 192.168.120.251:5555 shell getprop ro.board.platform
```

在 Orange Pi 5 Max 上，预期输出为 `rk3588`。

### 5. 常见问题

- **ADB 已连接但黑屏**：执行 `adb -s 192.168.120.251:5555 logcat -b crash -d | tail -100`，查看系统崩溃日志。
- **提示连接互联网但浏览器无法解析域名**：先用 `adb -s 192.168.120.251:5555 shell curl -I https://www.baidu.com/` 测试。若命令行能访问，检查「设置 → 应用 → 浏览器 → WLAN 流量用量 → 允许网络访问」。
- **投屏报 Opus 初始化失败**：使用上面的 AAC 命令。可通过 `scrcpy -s 192.168.120.251:5555 --list-encoders` 查看可用编码器。
