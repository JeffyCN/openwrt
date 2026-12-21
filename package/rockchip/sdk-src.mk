# SPDX-License-Identifier: GPL-2.0-only
#
# Shared source-prepare helper for Rockchip userspace packages.
# Include this file AFTER $(INCLUDE_DIR)/package.mk (and before BuildPackage)
# after setting PKG_SDK_SRC (and optionally PKG_MIRRORS_COMMIT).
#
# If SDK_SRC_ROOT/<PKG_SDK_SRC> exists locally (for example, populated by
# scripts/rockchip-fetch-external.sh), sources are synced from it.
# Otherwise, when PKG_MIRRORS_COMMIT is set, OpenWrt fetches the exact
# pinned commit directly from https://github.com/JeffyCN/mirrors.git.

SDK_SRC_ROOT ?= $(abspath $(TOPDIR)/../external)
SDK_SRC_DIR := $(SDK_SRC_ROOT)/$(PKG_SDK_SRC)
PKG_MIRRORS_URL ?= https://github.com/JeffyCN/mirrors.git

ifneq ($(wildcard $(SDK_SRC_DIR)),)
PKG_SOURCE:=
PKG_SOURCE_URL:=
PKG_HASH:=
# Track only non-VCS top-level entries to avoid scanning large .git trees.
PKG_FILE_DEPENDS += $(filter-out $(SDK_SRC_DIR)/.git $(SDK_SRC_DIR)/.svn $(addprefix $(SDK_SRC_DIR)/,$(PKG_SDK_EXCLUDES)),$(wildcard $(SDK_SRC_DIR)/*))

define Build/Prepare
	rm -rf $(PKG_BUILD_DIR)
	mkdir -p $(PKG_BUILD_DIR)
	rsync -a --exclude='.git' --exclude='.svn' --exclude='*~' --exclude='*.swp' \
		$(foreach ex,$(PKG_SDK_EXCLUDES),--exclude='$(ex)') \
		"$(SDK_SRC_DIR)/" "$(PKG_BUILD_DIR)/"
	$(Build/Patch)
endef
else ifneq ($(PKG_MIRRORS_COMMIT),)
PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=$(PKG_MIRRORS_URL)
PKG_SOURCE_VERSION:=$(PKG_MIRRORS_COMMIT)
PKG_SOURCE_SUBDIR:=$(PKG_NAME)-$(PKG_VERSION)
PKG_SOURCE:=$(PKG_NAME)-$(PKG_VERSION)-$(PKG_MIRRORS_COMMIT).tar.xz
PKG_MIRROR_HASH:=$(or $(PKG_MIRRORS_HASH),skip)
PKG_HASH:=$(or $(PKG_MIRRORS_HASH),skip)
endif
