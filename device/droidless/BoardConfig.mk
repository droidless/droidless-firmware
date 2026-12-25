# droidless board config — static partitions (no super.img, no dynamic partitions)
# so the emulator's -system/-vendor/-product flags mount the images directly.

TARGET_CPU_ABI := x86_64
TARGET_ARCH := x86_64
TARGET_ARCH_VARIANT := x86_64
TARGET_2ND_ARCH_VARIANT := x86_64

# Disable dynamic partitions — build static mountable images
BOARD_USE_DYNAMIC_PARTITIONS := false
BOARD_SUPER_PARTITION_SIZE := 0
BOARD_SUPER_PARTITION_GROUPS :=

# Inherit goldfish common board config
include device/generic/goldfish/board/BoardConfigCommon.mk
