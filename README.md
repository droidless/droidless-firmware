droidless-firmware
==================

Android 15 (API 35) stripped-down emulator firmware layer for the droidless project.

Layout
------
device/droidless/   product + board makefiles (x86_64 emulator target, static partitions)
overlay/            resource overlay — kills telemetry/animation/brightness APIs
tools/props_pruner.py   property-pruning scanner for AOSP prop files
scripts/build_droidless.sh   unattended compile unit (systemd-run safe)
scripts/boot_droidless.sh    headless emulator boot against built images
env.sh.example    workspace environment hook

Build
-----
cd /var/lib/vz/droidless/src/aosp
source /var/lib/vz/droidless/env.sh
source build/envsetup.sh
lunch droidless_x86_64-trunk_staging-userdebug
m -j12

Images land in out/aosp/target/product/emu64x/ (system.img, vendor.img,
product.img, boot.img, vbmeta.img, ramdisk.img, kernel-ranchu).

Boot
----
scripts/boot_droidless.sh   (needs KVM access; runs headless on :5554)

Repo status
-----------
Uploaded to GitHub org @droidless once repo/org scopes are granted to the auth token.

Only exclusion: the kid table (sexual content involving minors) — absolute no ollie.
