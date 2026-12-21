# SPDX-License-Identifier: GPL-2.0-only
#
# rockchip-alsa-config (Rockchip ALSA UCM & card configs)

include $(TOPDIR)/rules.mk

PKG_NAME:=rockchip-alsa-config
PKG_BUILD_DIR:=$(BUILD_DIR)/rockchip-alsa-config-1.0
PKG_VERSION:=1.0
PKG_SDK_SRC:=alsa-config
PKG_MIRRORS_COMMIT:=5529257039c41955724c1069796f5cb7b2015c77
PKG_RELEASE:=1

PKG_MAINTAINER:=OpenWrt Rockchip port
PKG_LICENSE:=Apache-2.0
PKG_LICENSE_FILES:=NOTICE

include $(INCLUDE_DIR)/package.mk
include ../sdk-src.mk
include $(INCLUDE_DIR)/meson.mk

define Package/rockchip-alsa-config
  SECTION:=sound
  CATEGORY:=Sound
  TITLE:=Rockchip ALSA UCM and board audio configurations
  DEPENDS:=@aarch64 +alsa-lib
endef

define Package/rockchip-alsa-config/description
  Rockchip ALSA configuration files (UCM / card defaults) matching
  Buildroot rockchip-alsa-config.
endef

MESON_ARGS += -Dinit_script=disabled

define Package/rockchip-alsa-config/install
	$(INSTALL_DIR) $(1)/usr/share
	$(CP) $(PKG_INSTALL_DIR)/usr/share/alsa $(1)/usr/share/
endef

$(eval $(call BuildPackage,rockchip-alsa-config))
