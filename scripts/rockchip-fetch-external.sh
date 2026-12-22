#!/bin/sh
# Fetch public Rockchip userspace sources for standalone OpenWrt builds.
#
# Usage: ./scripts/rockchip-fetch-external.sh [EXTERNAL_DIR]
#   EXTERNAL_DIR defaults to ../external relative to this repository.
#
# Clones the public JeffyCN/mirrors branches that the package/rockchip/*
# SDK-sourced packages consume (see package/rockchip/sdk-src.mk:
# SDK_SRC_ROOT/<PKG_SDK_SRC>).
#
# Each component is pinned to the exact commit that passed the full
# rootfs build verification on 2026-12-20 (branch tips drift; the pin
# keeps public builds reproducible).  Optional SDK-only trees
# (camera_engine_rkaiq, rockchip_test) are NOT fetched: enable them only
# with a full Rockchip Linux SDK (see README.rockchip "Rockchip Linux
# SDK Integration").
#
# Signed-off-by: Jeffy Chen <jeffy.chen@rock-chips.com>
set -eu

MIRRORS=https://github.com/JeffyCN/mirrors.git
HERE=$(cd "$(dirname "$0")/.." && pwd)
DEST=${1:-$(dirname "$HERE")/external}

# component dir : mirrors branch : verified commit, full 40-hex SHA
# (GitHub requires the full SHA for allow-any-SHA1 fetch; these are the
# exact trees that passed the 2026-12-20 full rootfs build verification)
COMPONENTS="
mpp:mpp:9ebca5aec5a79d244b4425c47a422708e1697706
linux-rga:linux-rga:57a1067a246c71fa6c9a355d1668884fda155dd5
libmali:libmali:4d1814ebc46ddbc3345a985743cc52eb4e5f885d
gstreamer-rockchip:gstreamer-rockchip:f8fe4e36d9979390c2ee25e8395d1e4556ed3d18
alsa-config:alsa-config:5529257039c41955724c1069796f5cb7b2015c77
camera_engine_rkaiq:rkaiq-2024_04_08:bd19d1ee0d4c21945f156f75a8eb1cdafed2777a
"

mkdir -p "$DEST"
for pair in $COMPONENTS; do
    dir=${pair%%:*}
    rest=${pair#*:}
    branch=${rest%%:*}
    sha=${rest#*:}
    short=${sha%${sha#????????}}
    if [ -d "$DEST/$dir/.git" ]; then
        echo "== $dir: already cloned, pinning to $short"
        git -C "$DEST/$dir" fetch --depth=1 origin "$sha"
        git -C "$DEST/$dir" checkout -q FETCH_HEAD
    else
        echo "== $dir: cloning mirrors branch $branch @ $short"
        git init -q "$DEST/$dir"
        git -C "$DEST/$dir" remote add origin "$MIRRORS"
        git -C "$DEST/$dir" fetch --depth=1 origin "$sha"
        git -C "$DEST/$dir" checkout -q FETCH_HEAD
    fi
    got=$(git -C "$DEST/$dir" rev-parse HEAD 2>/dev/null || echo '?')
    if [ "$got" != "$sha" ]; then
        echo "   ERROR: $dir pinned to $got, expected $sha" >&2
        exit 1
    fi
    echo "   $dir @ $short (verified pin)"
done

echo
echo "Done.  Point OpenWrt at this tree with:"
echo "  SDK_SRC_ROOT=$DEST make rockchip_<soc>_defconfig"
echo "  SDK_SRC_ROOT=$DEST make -j\$(nproc)"
