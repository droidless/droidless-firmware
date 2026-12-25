#
# droidless_x86_64 product
#
# Android 15 (API 35), x86_64 emulator target, aggressively stripped.
# Base: device/generic/goldfish/64bitonly/product/sdk_slim_x86_64.mk (ATD slim)
#
# Design goals, in order:
#   1. boot on the standard goldfish/emu64x emulator with no vendor blobs
#   2. no telemetry surface: no Google apps, no GMS, no analytics, no ad services
#   3. fewest possible system APIs and settings exposed to apps
#   4. lowest idle power draw the emulator can express
#
# Inherit order matters: droidless overrides must come AFTER the slim base.

PRODUCT_USE_DYNAMIC_PARTITIONS := false

BOARD_EMULATOR_DYNAMIC_PARTITIONS_SIZE := 0
BOARD_SUPER_PARTITION_SIZE := 0

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)

ifeq (droidless_x86_64,$(TARGET_PRODUCT))
PRODUCT_ENFORCE_ARTIFACT_PATH_REQUIREMENTS := relaxed
endif

# goldfish slim vendor config first (overwrites handheld_core_hardware.xml)
$(call inherit-product, device/generic/goldfish/slim/vendor.mk)
$(call inherit-product, device/generic/goldfish/board/emu64x/details.mk)
$(call inherit-product, device/generic/goldfish/product/slim_handheld.mk)
$(call inherit-product, device/droidless/droidless_base.mk)

# Force static (non-dynamic) partitions so the emulator's -system/-vendor/-product
# flags mount the images directly instead of looking for /dev/block/by-name/super.
BOARD_USE_DYNAMIC_PARTITIONS := false
BOARD_SUPER_PARTITION_SIZE := 0
BOARD_SUPER_PARTITION_GROUPS :=
BOARD_EMULATOR_DYNAMIC_PARTITIONS_SIZE := 0
BOARD_EMULATOR_DYNAMIC_PARTITIONS_PARTITION_LIST :=
    development/sys-img/images_atd_source.prop_template

PRODUCT_BRAND := droidless
PRODUCT_NAME := droidless_x86_64
PRODUCT_DEVICE := emu64x
PRODUCT_MODEL := droidless
PRODUCT_MANUFACTURER := droidless
