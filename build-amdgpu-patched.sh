#!/bin/bash
# Rebuild the patched amdgpu.ko for kernel 7.3.4-310.t2.fc45.x86_64.
# Produces ~/amdgpu-patched.ko.xz (strip-debug, xz --check=crc32 - the kernel
# module decompressor rejects CRC64). Install: copy over the stock module path,
# depmod, reboot. Rollback: restore ~/amdgpu.ko.xz.stock-backup the same way.
# Recipe notes (IMPROVEMENTS.md s22): stock config verbatim is essential -
# DEBUG_INFO_BTF_MODULES changes sizeof(struct module) (1344 vs 1280) and
# SCHED_CLASS_EXT changes task_struct layout; pahole must be on hand for BTF.
set -euo pipefail
SRC=${1:-$HOME/linux-src}
KVER=$(uname -r)
CFG=/boot/config-$KVER
PATCH="$(cd "$(dirname "$0")" && pwd)/amdgpu-navi10-ppt-min.patch"
export LD_LIBRARY_PATH=$HOME/pahole-root/usr/lib64:${LD_LIBRARY_PATH:-}
PAHOLE=${PAHOLE:-$HOME/pahole-root/usr/bin/pahole}

cd "$SRC"
git checkout -f v7.3.4
sed -i 's/^EXTRAVERSION =.*/EXTRAVERSION = -310.t2.fc45/' Makefile
git apply --check "$PATCH" && git apply "$PATCH"
cp "$CFG" .config
scripts/config --enable SCHED_CLASS_EXT --enable EXT_GROUP_SCHED --enable EXT_SUB_SCHED
make PAHOLE="$PAHOLE" olddefconfig
grep -q '^CONFIG_DEBUG_INFO_BTF=y' .config && grep -q '^CONFIG_SCHED_CLASS_EXT=y' .config || {
  echo "config drift: BTF/SCX not set - check pahole on PATH ($PAHOLE)"; exit 1; }
find drivers/gpu/drm/amd -name "*.o" -delete; find drivers/gpu/drm/amd -name "*.ko" -delete
find drivers/gpu/drm/amd -name "*.mod*" -delete
make LOCALVERSION=.x86_64 PAHOLE="$PAHOLE" prepare
grep -q '7.3.4-310.t2.fc45.x86_64' include/generated/utsrelease.h || {
  echo "UTS_RELEASE mismatch"; exit 1; }
make LOCALVERSION=.x86_64 PAHOLE="$PAHOLE" KBUILD_MODPOST_WARN=1 -j16 M=drivers/gpu/drm/amd/amdgpu modules
readelf -sW drivers/gpu/drm/amd/amdgpu/amdgpu.ko | grep __this_module
cp drivers/gpu/drm/amd/amdgpu/amdgpu.ko /tmp/amdgpu-patched.ko
strip --strip-debug /tmp/amdgpu-patched.ko
xz -9 --check=crc32 -kf /tmp/amdgpu-patched.ko
cp /tmp/amdgpu-patched.ko.xz ~/amdgpu-patched.ko.xz
echo "built: ~/amdgpu-patched.ko.xz  vermagic:"
modinfo ~/amdgpu-patched.ko.xz | grep vermagic
echo "install: sudo cp ~/amdgpu-patched.ko.xz /lib/modules/$KVER/kernel/drivers/gpu/drm/amd/amdgpu/amdgpu.ko.xz && sudo depmod -a $KVER && sudo reboot"
