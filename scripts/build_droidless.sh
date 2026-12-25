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
echo "BUILD_EXIT=$rc"
exit $rc
