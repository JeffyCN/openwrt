# SPDX-License-Identifier: GPL-2.0-only
#
# rockchip-defaults (configurable first-boot system, Dropbear & network defaults)

include $(TOPDIR)/rules.mk

PKG_NAME:=rockchip-defaults
PKG_VERSION:=1.0
PKG_RELEASE:=1
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)

PKG_MAINTAINER:=OpenWrt Rockchip port
PKG_LICENSE:=GPL-2.0-only
PKG_CONFIG_DEPENDS:= \
	CONFIG_ROCKCHIP_HOSTNAME \
	CONFIG_ROCKCHIP_TIMEZONE \
	CONFIG_ROCKCHIP_ROOT_PASSWORD \
	CONFIG_ROCKCHIP_DROPBEAR_CONFIG \
	CONFIG_ROCKCHIP_DROPBEAR_PORT \
	CONFIG_ROCKCHIP_DROPBEAR_PASSWORD_AUTH \
	CONFIG_ROCKCHIP_DROPBEAR_ROOT_PASSWORD_AUTH \
	CONFIG_ROCKCHIP_DROPBEAR_INTERFACE \
	CONFIG_ROCKCHIP_NETWORK_ADAPTIVE \
	CONFIG_ROCKCHIP_NETWORK_PROTO \
	CONFIG_ROCKCHIP_NETWORK_PERSIST_RANDOM_MAC \
	CONFIG_ROCKCHIP_NETWORK_FORCE_LINK

include $(INCLUDE_DIR)/package.mk

define Package/rockchip-defaults
  SECTION:=base
  CATEGORY:=Base system
  TITLE:=Rockchip configurable system, Dropbear and network defaults
  DEPENDS:=@TARGET_rockchip
endef

define Package/rockchip-defaults/description
  Configurable first-boot UCI defaults for Rockchip OpenWrt images:
  system hostname, timezone, root password (hashed at build time),
  Dropbear SSH settings, and adaptive eth* network configuration.
endef

define Package/rockchip-defaults/config
	if PACKAGE_rockchip-defaults

	config ROCKCHIP_HOSTNAME
		string "Default system hostname"
		default "rockchip"
		help
		  System hostname applied on first boot (empty to keep OpenWrt
		  default). Chip fragments typically override this per SoC.

	config ROCKCHIP_TIMEZONE
		string "Default system timezone"
		default "UTC"
		help
		  POSIX TZ string for system.@system[0].timezone (empty to keep
		  OpenWrt default).

	config ROCKCHIP_ROOT_PASSWORD
		string "Default root password (plaintext or $6$ hash)"
		default "rockchip"
		help
		  Initial root password applied on first boot when root has no
		  password set. Plaintext values are hashed to SHA-512 crypt at
		  build time so no plaintext secret is stored in the rootfs.
		  Values starting with '$' are treated as pre-hashed shadow
		  entries. Leave empty to keep root passwordless.

	config ROCKCHIP_DROPBEAR_CONFIG
		bool "Configure Dropbear SSH defaults"
		default y

	if ROCKCHIP_DROPBEAR_CONFIG

	config ROCKCHIP_DROPBEAR_PORT
		int "Dropbear SSH listening port"
		range 1 65535
		default 22

	config ROCKCHIP_DROPBEAR_PASSWORD_AUTH
		bool "Allow SSH password authentication"
		default y

	config ROCKCHIP_DROPBEAR_ROOT_PASSWORD_AUTH
		bool "Allow root SSH password login"
		default y

	config ROCKCHIP_DROPBEAR_INTERFACE
		string "Restrict Dropbear to interface (empty = all)"
		default ""
		help
		  UCI interface name (e.g. lan, wan). Leave empty to listen on
		  all interfaces.

	endif

	config ROCKCHIP_NETWORK_ADAPTIVE
		bool "Auto-configure all eth* interfaces"
		default y
		help
		  Install a minimal loopback /etc/config/network and configure
		  all detected eth* NICs on first boot instead of static br-lan.

	if ROCKCHIP_NETWORK_ADAPTIVE

	config ROCKCHIP_NETWORK_PROTO
		string "Default eth* interface protocol"
		default "dhcp"
		help
		  UCI network proto for auto-discovered eth* interfaces
		  (typically dhcp).

	config ROCKCHIP_NETWORK_PERSIST_RANDOM_MAC
		bool "Persist generated MAC for kernel-random eth* NICs"
		default y
		help
		  Generate and save a locally-administered MAC (02:...) when the
		  kernel reports addr_assign_type == 1 (random address).

	config ROCKCHIP_NETWORK_FORCE_LINK
		bool "Set force_link=1 on eth* interfaces"
		default y
		help
		  Keep udhcpc alive during slow PHY autonegotiation.

	endif

	endif
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Compile
endef

define Package/rockchip-defaults/install
	python3 ./files/render-defaults.py \
		--config "$(TOPDIR)/.config" \
		--templates "./files" \
		--dest "$(1)"
endef

$(eval $(call BuildPackage,rockchip-defaults))
