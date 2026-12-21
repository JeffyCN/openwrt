#!/usr/bin/env bash
set -euo pipefail

# Collect or audit pre-downloaded source archives under archives/ for the
# active OpenWrt .config (Buildroot-style archives/ offline cache).
#
# Usage:
#   scripts/rockchip-sync-archives.sh [--github|--all|--check] [--prune]
#
# Modes:
#   --github (default): sync all GitHub, googleapis, and git-based archives
#   --all:              sync every source archive required by .config
#   --check:            report missing or hash-mismatched archives without writing
# Options:
#   --prune:            remove archives/ files not in the selected set

TOPDIR="$(cd "$(dirname "$0")/.." && pwd)"
ARCHIVES_DIR="${ARCHIVES_DIR:-$TOPDIR/archives}"
DL_DIR="${DL_DIR:-$TOPDIR/dl}"

MODE="github"
PRUNE=0

for arg in "$@"; do
	case "$arg" in
		--github) MODE="github" ;;
		--all) MODE="all" ;;
		--check) MODE="check" ;;
		--prune) PRUNE=1 ;;
		-h|--help)
			cat <<'EOF'
Collect or audit pre-downloaded source archives under archives/ for the
active OpenWrt .config (Buildroot-style archives/ offline cache).

Usage:
  scripts/rockchip-sync-archives.sh [--github|--all|--check] [--prune]

Modes:
  --github (default): sync all GitHub, googleapis, and git-based archives
  --all:              sync every source archive required by .config
  --check:            report missing or hash-mismatched archives without writing
Options:
  --prune:            remove archives/ files not in the selected set
EOF
			exit 0
			;;
		*)
			echo "ERROR: unknown argument: $arg" >&2
			exit 1
			;;
	esac
done

if [ ! -r "$TOPDIR/.config" ]; then
	echo "ERROR: $TOPDIR/.config not found; run make rockchip_<soc>_defconfig first." >&2
	exit 1
fi

python3 - "$TOPDIR" "$DL_DIR" "$ARCHIVES_DIR" "$MODE" "$PRUNE" <<'PY'
import hashlib
import os
import re
import shutil
import subprocess
import sys

topdir, dl_dir, archives_dir, mode, prune = sys.argv[1:6]
prune = prune == "1"

fake_dl = "/tmp/.openwrt-archive-scan-nonexistent"
all_files = {}

for sub in ("tools/download", "toolchain/download", "package/download", "target/download"):
    proc = subprocess.run(
        ["env", "-u", "OPENWRT_BUILD", "make", "-n", f"DL_DIR={fake_dl}", "V=s", sub],
        cwd=topdir,
        text=True,
        capture_output=True,
        check=True,
    )
    out = proc.stdout + "\n" + proc.stderr
    for line in out.splitlines():
        if "download.pl" not in line and "dl_github_archive.py" not in line and "remote add origin" not in line:
            continue
        m = re.search(r'scripts/download\.pl\s+"[^"]*"\s+"([^"]+)"\s+"([^"]*)"\s+"([^"]*)"(.*)', line)
        if m:
            fn, h, _, rest = m.groups()
            rest_head = re.split(r"\|\||&&|'", rest)[0]
            urls = [u for u in re.findall(r'"([^"]+)"', rest_head) if u and ("//" in u or u.startswith("@"))]
            ent = all_files.setdefault(fn, {"urls": set(), "hash": "", "method": "default"})
            ent["urls"].update(urls)
            if h and h not in ("x", "skip"):
                ent["hash"] = h
        m2 = re.search(r'dl_github_archive\.py.*?--url="([^"]+)".*?--source="([^"]+)"', line)
        if m2:
            url, fn = m2.groups()
            ent = all_files.setdefault(fn, {"urls": set(), "hash": "", "method": "github_archive"})
            ent["urls"].add(url)
            ent["method"] = "github_archive"
        m3 = re.search(r'remote add origin\s+(\S+).*?\bmv\s+\S+/tmp/dl/([^\s;&\'"]+)', line)
        if m3:
            url, fn = m3.groups()
            ent = all_files.setdefault(fn, {"urls": set(), "hash": "", "method": "git"})
            ent["urls"].add(url)
            ent["method"] = "git"


def matches_github_or_git(info):
    if info["method"] in ("github_archive", "git"):
        return True
    return any(
        re.search(r"github\.com|@GITHUB|githubusercontent|googleapis\.com|googlesource\.com", u, re.I)
        for u in info["urls"]
    )


def file_hash(path, expected):
    algo = hashlib.md5() if len(expected) == 32 else hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1048576), b""):
            algo.update(chunk)
    return algo.hexdigest()


selected = {
    fn: info
    for fn, info in sorted(all_files.items())
    if mode == "all" or matches_github_or_git(info)
}

if mode == "check":
    missing = []
    bad = []
    ok = 0
    for fn, info in selected.items():
        ap = os.path.join(archives_dir, fn)
        if not os.path.isfile(ap):
            missing.append(fn)
            continue
        exp = info["hash"]
        if exp and file_hash(ap, exp) != exp:
            bad.append(fn)
            continue
        ok += 1
    print(f"archives check ({len(selected)} selected): ok={ok}, missing={len(missing)}, hash_mismatch={len(bad)}")
    for fn in missing:
        print(f"  MISSING: {fn}")
    for fn in bad:
        print(f"  BADHASH: {fn}")
    sys.exit(1 if (missing or bad) else 0)

os.makedirs(archives_dir, exist_ok=True)
copied = 0
kept = 0
missing_dl = []
total_bytes = 0

for fn, info in selected.items():
    src = os.path.join(dl_dir, fn)
    dst = os.path.join(archives_dir, fn)
    exp = info["hash"]
    if os.path.isfile(dst) and (not exp or file_hash(dst, exp) == exp):
        kept += 1
        total_bytes += os.path.getsize(dst)
        continue
    if not os.path.isfile(src):
        missing_dl.append(fn)
        continue
    if exp and file_hash(src, exp) != exp:
        sys.exit(f"ERROR: hash mismatch in {src} (expected {exp})")
    if os.path.exists(dst):
        os.unlink(dst)
    shutil.copy2(src, dst)
    copied += 1
    total_bytes += os.path.getsize(dst)

pruned = 0
if prune:
    for entry in sorted(os.listdir(archives_dir)):
        ep = os.path.join(archives_dir, entry)
        if os.path.isfile(ep) and entry not in selected:
            os.unlink(ep)
            pruned += 1

print(
    f"Synced {len(selected)} archives to {archives_dir} "
    f"(copied={copied}, kept={kept}, pruned={pruned}, total={total_bytes / 1048576:.1f} MB)"
)
if missing_dl:
    print("Missing from dl/ (run 'make download' first):", file=sys.stderr)
    for fn in missing_dl:
        print(f"  {fn}", file=sys.stderr)
    sys.exit(1)
PY
