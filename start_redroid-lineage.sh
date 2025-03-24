#! /bin/sh
docker run -itd --privileged \
  --name redroid-lineage \
  --rm \
  -v ~/redroid-lineage-data:/data \
  -v /dev/mali0:/dev/mali0 \
  -p 5555:5555 \
  redroid-lineage \
  androidboot.redroid_gpu_mode=mali \
  androidboot.redroid_radio=1 \
  androidboot.redroid_wifi=1 \
  androidboot.redroid_wifi_gateway=10.100.200.1/24 \
  androidboot.redroid_height=1920 \
  androidboot.redroid_width=1080 \
  androidboot.redroid_magisk=0
