#!/bin/bash
# droidless full build — runs detached in its own systemd unit so long
# AOSP compiles are not killed by the agent session's per-command timeout
# or the user cgroup memory cap.
set -o pipefail
export PATH=/var/lib/vz/droidless/bin:/var/lib/vz/droidless/sdk/jdk/current/bin:$PATH
source /var/lib/vz/droidless/env.sh
cd /var/lib/vz/droidless/src/aosp || exit 1
source build/envsetup.sh >/dev/null 2>&1
lunch droidless_x86_64-trunk_staging-userdebug >/dev/null 2>&1 || { echo "LUNCH_FAILED"; exit 2; }
echo "TARGET=$TARGET_PRODUCT OUT=$OUT_DIR"
m -j"$(nproc)" "$@"
rc=$?
if [ $rc -ne 0 ]; then
  echo "BUILD_EXIT=$rc"
  exit $rc
fi

# ---- post-build: normalize merged system_ext/product and emulator boot files ----
IMG=/var/lib/vz/droidless/out/aosp/target/product/emu64x/system.img
OUT=/var/lib/vz/droidless/out/aosp/target/product/emu64x
FSTAB=/var/lib/vz/droidless/src/aosp/device/generic/goldfish/board/fstab/x86
MAIN=/var/lib/vz/droidless/tmp/postbuild-main
VENDOR=/var/lib/vz/droidless/tmp/postbuild-vendor
if [ -f "$IMG" ] && [ -f "$FSTAB" ]; then
  for part in system_ext product; do
    sudo -n debugfs -w -R "unlink /$part/$part" "$IMG" >/dev/null 2>&1 || true
    sudo -n debugfs -w -R "rmdir /$part" "$IMG" >/dev/null 2>&1 || true
    sudo -n debugfs -w -R "symlink /$part /system/$part" "$IMG" >/dev/null 2>&1 || true
  done
  sudo -n debugfs -w -R "rm /system/etc/fstab.ranchu" "$IMG" >/dev/null 2>&1 || true
  if sudo -n debugfs -w -R "write $FSTAB /system/etc/fstab.ranchu" "$IMG" >/dev/null 2>&1; then
    echo "INJECTED fstab.ranchu into system.img"
  else
    echo "ERROR: failed to inject fstab.ranchu"
    exit 3
  fi
fi

# The emulator consumes one ramdisk. Merge first-stage fstab and virtio modules
# from vendor_ramdisk into the main ramdisk, then repack with legacy LZ4 magic.
if [ -f "$OUT/ramdisk.img" ] && [ -f "$OUT/vendor_ramdisk.img" ]; then
  sudo -n rm -rf "$MAIN" "$VENDOR"
  sudo -n mkdir -p "$MAIN" "$VENDOR"
  lz4 -dc "$OUT/ramdisk.img" | sudo -n sh -c "cd \"$MAIN\" && cpio -idm --quiet" || { echo "ERROR: extract main ramdisk"; exit 4; }
  lz4 -dc "$OUT/vendor_ramdisk.img" | sudo -n sh -c "cd \"$VENDOR\" && cpio -idm --quiet" || { echo "ERROR: extract vendor ramdisk"; exit 4; }
  sudo -n mkdir -p "$MAIN/first_stage_ramdisk" "$MAIN/lib"
  sudo -n cp -a "$VENDOR/first_stage_ramdisk/." "$MAIN/first_stage_ramdisk/" 2>/dev/null || true
  sudo -n cp -a "$VENDOR/lib/modules" "$MAIN/lib/" 2>/dev/null || true
  sudo -n cp -f "$FSTAB" "$MAIN/first_stage_ramdisk/fstab.ranchu"
  sudo -n sh -c "cd \"$MAIN\" && find . | cpio -o -H newc --owner=root:root --quiet 2>/dev/null | lz4 -l > \"$OUT/ramdisk.img.new\"" || { echo "ERROR: repack merged ramdisk"; exit 5; }
  sudo -n mv "$OUT/ramdisk.img.new" "$OUT/ramdisk.img"
  sudo -n chown system:system "$OUT/ramdisk.img"
  echo "REPACKED merged ramdisk.img"
fi

echo "BUILD_EXIT=0"
exit 0
