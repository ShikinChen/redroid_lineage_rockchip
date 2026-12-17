#!/bin/bash
set -euo pipefail

if [[ ${1:-} == --19.1 ]]; then
    shift
    exec docker run -itd --privileged --name redroid-lineage --rm \
        -v "$HOME/redroid-lineage-data:/data" -v /dev/mali0:/dev/mali0 -p 5555:5555 \
        redroid-lineage androidboot.redroid_gpu_mode=mali androidboot.redroid_radio=1 \
        androidboot.redroid_wifi=1 androidboot.redroid_wifi_gateway=10.100.200.1/24 \
        androidboot.redroid_height=1920 androidboot.redroid_width=1080 androidboot.redroid_magisk=0 "$@"
fi

gpu_mode=${REDROID_GPU_MODE:-host}
setup_wizard=${REDROID_SETUP_WIZARD:-0}
extra_args=()
for arg in "$@"; do
    case "$arg" in
        androidboot.redroid_setup_wizard=*) setup_wizard=${arg#*=} ;;
        *) extra_args+=("$arg") ;;
    esac
done
case "$setup_wizard" in
    0|1) ;;
    *) echo 'REDROID_SETUP_WIZARD 必须为 0 或 1。' >&2; exit 1 ;;
esac
devices=()
case "$gpu_mode" in
    guest) ;;
    auto|host)
        if [[ -c /dev/mali0 ]]; then
            devices=(--device /dev/mali0)
        elif [[ "$gpu_mode" == host ]]; then
            printf '未找到 GPU 设备 /dev/mali0。\n' >&2
            exit 1
        fi
        ;;
    *)
        printf 'REDROID_GPU_MODE 必须为 guest、auto 或 host。\n' >&2
        exit 1
        ;;
esac

exec docker run -itd --privileged --name redroid-lineage-22.2 --rm \
    "${devices[@]}" -v "$HOME/redroid-lineage-22.2-data:/data" \
    -p "${REDROID_ADB_BIND:-127.0.0.1}:5555:5555" "${REDROID_IMAGE:-redroid-lineage:22.2}" \
    "androidboot.redroid_gpu_mode=$gpu_mode" \
    "androidboot.redroid_setup_wizard=$setup_wizard" \
    androidboot.redroid_height=1920 androidboot.redroid_width=1080 androidboot.redroid_dpi=320 "${extra_args[@]}"
