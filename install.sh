#!/bin/sh
# Install the Night Light fix on a connected gbOS86 host (needs adb + root).
set -e
cd "$(dirname "$0")"

D=/data/adb/modules/gbos86-nightlight-fix

adb push module/post-fs-data.sh /data/local/tmp/post-fs-data.sh >/dev/null
adb push module/module.prop /data/local/tmp/module.prop >/dev/null

adb shell "su -c '
set -e
mkdir -p $D
cp /data/local/tmp/post-fs-data.sh $D/post-fs-data.sh
cp /data/local/tmp/module.prop $D/module.prop
chown -R 0:0 $D
chmod 755 $D/post-fs-data.sh
chmod 644 $D/module.prop
sync
echo \"-- module installed\"
ls -l $D
'"

echo
echo "Reboot once so KernelSU runs post-fs-data.sh before SurfaceFlinger starts."
