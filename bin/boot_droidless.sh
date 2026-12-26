#!/bin/bash
export DISPLAY=${DISPLAY:-:1}
# Boot the droidless AOSP 15 build headlessly.
# The emulator's -sysdir wants canonical filenames (system.img, vendor.img,
# ramdisk.img, kernel-ranchu), so stage a sysdir with symlinks to our -qemu images.
export PATH=/var/lib/vz/droidless/bin:/var/lib/vz/droidless/sdk/jdk/current/bin:$PATH
source /var/lib/vz/droidless/env.sh
export LD_LIBRARY_PATH="$ANDROID_SDK_ROOT/emulator/lib64:$ANDROID_SDK_ROOT/emulator/lib64/qt/lib:$LD_LIBRARY_PATH"

IMG=/var/lib/vz/droidless/out/aosp/target/product/emu64x
SYS=/var/lib/vz/droidless/out/droidless-sysdir
AVD=/var/lib/vz/droidless/sdk/avd/droidless.avd

pkill -f "qemu-system-x86_64" 2>/dev/null
sleep 3

mkdir -p "$SYS"
ln -sf "$IMG/system.img"            "$SYS/system.img"
ln -sf "$IMG/vendor.img"            "$SYS/vendor.img"
ln -sf "$IMG/product.img"           "$SYS/product.img"
ln -sf "$IMG/ramdisk.img"           "$SYS/ramdisk.img"
ln -sf "$IMG/kernel-ranchu"         "$SYS/kernel-ranchu"
ln -sf "$IMG/userdata.img"          "$SYS/userdata.img"
ln -sf "$IMG/cache.img"             "$SYS/cache.img"
ln -sf "$IMG/encryptionkey.img"     "$SYS/encryptionkey.img"
ln -sf "$IMG/vbmeta.img"            "$SYS/vbmeta.img"
ln -sf "$IMG/vendor_boot.img"       "$SYS/vendor_boot.img"
ln -sf "$IMG/advancedFeatures.ini"  "$SYS/advancedFeatures.ini" 2>/dev/null
ln -sf "$IMG/source.properties"     "$SYS/source.properties" 2>/dev/null

rm -f "$AVD/userdata-qemu.img" "$AVD/cache.img" 2>/dev/null

emulator \
  -avd droidless \
  -sysdir "$SYS" \
  -datadir "$AVD" \
  -no-audio \
  -gpu swiftshader_indirect \
  -no-boot-anim \
  -no-snapshot \
  -memory 4096 \
  -cores 4 \
  -port 5554 \
  -show-kernel \
  -verbose \
  -qemu -serial file:/var/lib/vz/droidless/logs/serial.log -append "androidboot.selinux=permissive"
rc=$?
echo "EMULATOR_EXIT=$rc"
exit $rc
