#!/usr/bin/env bash
set -euo pipefail

# Expand a Buildroot-style OpenWrt defconfig (supporting recursive #include
# directives and last-assignment-wins overrides) into .config and converge
# it via OpenWrt's Kconfig defconfig.

TOPDIR="$(cd "$(dirname "$0")/.." && pwd)"
DEFCFG="${1:-}"

if [ -z "$DEFCFG" ]; then
	echo "Usage: $0 <defconfig>" >&2
	exit 1
fi

if [ ! -r "$DEFCFG" ] && [ -r "$TOPDIR/configs/$DEFCFG" ]; then
	DEFCFG="$TOPDIR/configs/$DEFCFG"
fi

if [ ! -r "$DEFCFG" ]; then
	echo "ERROR: Defconfig not found: $DEFCFG" >&2
	exit 1
fi

EXT_KERNEL="${EXTERNAL_KERNEL_TREE:-}"
EXPLICIT_EXT_KERNEL=0
if [ -n "$EXT_KERNEL" ]; then
	EXPLICIT_EXT_KERNEL=1
elif [ -r "$TOPDIR/../kernel/Makefile" ]; then
	EXT_KERNEL="$(realpath "$TOPDIR/../kernel")"
fi

python3 - "$TOPDIR" "$DEFCFG" "$EXT_KERNEL" "$EXPLICIT_EXT_KERNEL" "${RK_ROOTFS_TYPE:-}" <<'PY'
import os
import re
import shutil
import sys

topdir, defcfg, ext_kernel, explicit_ext_kernel, rootfs_type = sys.argv[1:6]
configs_dir = os.path.join(topdir, "configs")
rk_configs_dir = os.path.join(configs_dir, "rockchip")

INC_RE = re.compile(r'^\s*#include\s+"([^"]+)"\s*$')
KEY_SET_RE = re.compile(r'^(CONFIG_[A-Za-z0-9_-]+)=')
KEY_UNSET_RE = re.compile(r'^#\s+(CONFIG_[A-Za-z0-9_-]+)\s+is\s+not\s+set\s*$')

seen = set()
active = []
entries = []  # ordered list of (key, line); later assignments override earlier ones


def resolve_include(inc, cur_dir):
    for base in (cur_dir, configs_dir, rk_configs_dir):
        cand = os.path.realpath(os.path.join(base, inc))
        if os.path.isfile(cand):
            return cand
    sys.exit(f"ERROR: included config not found: {inc!r} (from {cur_dir})")


def record_line(line):
    m = KEY_SET_RE.match(line) or KEY_UNSET_RE.match(line)
    if not m:
        return
    entries.append((m.group(1), line))


def expand(path):
    rpath = os.path.realpath(path)
    if rpath in active:
        cycle = " -> ".join(active + [rpath])
        sys.exit(f"ERROR: circular #include detected: {cycle}")
    if rpath in seen:
        return
    seen.add(rpath)
    active.append(rpath)
    cur_dir = os.path.dirname(rpath)
    with open(rpath, "r", encoding="utf-8") as fh:
        for raw in fh:
            line = raw.rstrip("\r\n")
            m = INC_RE.match(line)
            if m:
                expand(resolve_include(m.group(1), cur_dir))
            else:
                record_line(line)
    active.pop()


expand(defcfg)

# Last-assignment-wins deduplication so product overrides emit zero Kconfig warnings
final_map = {}
for key, line in entries:
    if key in final_map:
        del final_map[key]
    final_map[key] = line

if ext_kernel and (explicit_ext_kernel == "1" or "CONFIG_EXTERNAL_KERNEL_TREE" not in final_map):
    final_map["CONFIG_EXTERNAL_KERNEL_TREE"] = f'CONFIG_EXTERNAL_KERNEL_TREE="{ext_kernel}"'

if rootfs_type == "squashfs":
    final_map["CONFIG_TARGET_ROOTFS_SQUASHFS"] = "CONFIG_TARGET_ROOTFS_SQUASHFS=y"
    final_map["CONFIG_TARGET_ROOTFS_EXT4FS"] = "# CONFIG_TARGET_ROOTFS_EXT4FS is not set"
elif rootfs_type == "ext4":
    final_map["CONFIG_TARGET_ROOTFS_EXT4FS"] = "CONFIG_TARGET_ROOTFS_EXT4FS=y"
    final_map["CONFIG_TARGET_ROOTFS_SQUASHFS"] = "# CONFIG_TARGET_ROOTFS_SQUASHFS is not set"

out_path = os.path.join(topdir, ".config")
if os.path.exists(out_path):
    shutil.copy2(out_path, out_path + ".bak")
with open(out_path, "w", encoding="utf-8", newline="\n") as fh:
    for line in final_map.values():
        fh.write(line + "\n")
PY

# OpenWrt defconfig needs two passes to converge selected package sub-options
env -u OPENWRT_BUILD make -C "$TOPDIR" defconfig >/dev/null
env -u OPENWRT_BUILD make -C "$TOPDIR" defconfig >/dev/null
