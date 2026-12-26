# droidless — Android 15 stripped firmware for the goldfish x86_64 emulator

Build `droidless-15-x86_64` — verified booted in the Android Emulator with a live GUI window.

## Identity

| property | value |
|---|---|
| Android version | 15 (VanillaIceCream) |
| API level | 35 |
| display id | droidless-15-x86_64 |
| brand / model | droidless |
| fingerprint | droidless/droidless/droidless:VanillaIceCream/AP3A.241105.008/eng.system.00000000.000000:userdebug/test-keys |
| ro.droidless.stripped | 1 |
| ro.droidless.telemetry | 0 |
| ro.droidless.build | release |

## What was stripped

- No Google apps, no GMS, no Play Services, no analytics, no ad services.
- Telemetry disabled: `ro.statsd.enable=false`, `persist.traced.enable=0`, `ro.atd.telemetry=0`,
  `ro.config.nocheckin=1`, `debug.atrace.tags.enableflags=0`, `dalvik.vm.checkjni=false`.
- Wide color and HDR display disabled: `ro.surface_flinger.has_wide_color_display=false`,
  `ro.surface_flinger.has_HDR_display=false`.
- Setup wizard disabled: `ro.setupwizard.mode=DISABLED`.
- Dexopt downgrade after 1 day: `pm.dexopt.downgrade_after_inactive_days=1`.
- Carrier/telephony: `ro.telephony.default_network=0`, `telephony.lteOnCdmaDevice=0`.
- System packages trimmed to the essentials plus the minimal AOSP UI
  (Launcher3QuickStep, Settings, SystemUI) so the device is usable.

## Installed packages

170 packages total. Minimal set: launcher, Settings, SystemUI, files, gallery,
camera, messaging, phone, contacts, clock, calendar, keyboard.

## Boot stack

- Static (non-dynamic) partitions; emulator attaches vda=system, vdb=cache,
  vdc=userdata, vdd=encryptionkey, vde=vendor.
- Merged system_ext + product into system.img; `/system_ext` and `/product`
  are symlinks into `/system/system_ext` and `/system/system_product`.
- Single merged ramdisk: vendor_ramdisk fstab + virtio_blk modules folded in,
  repacked with legacy LZ4.
- SELinux permissive via init patch (`androidboot.selinux=permissive`).

## Screenshots

- `screenshots/home.png` — launcher home screen
- `screenshots/settings.png` — Settings root
- `screenshots/about.png` — About phone, build number `droidless-15-x86_64`
- `screenshots/apps.png` — All apps list
