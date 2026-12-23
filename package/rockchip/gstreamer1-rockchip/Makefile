# SPDX-License-Identifier: GPL-2.0-only
#
# gstreamer1-rockchip (mpp/rga gstreamer elements)

include $(TOPDIR)/rules.mk

PKG_NAME:=gstreamer1-rockchip
PKG_BUILD_DIR:=$(BUILD_DIR)/gstreamer1-rockchip-1.0.0
PKG_VERSION:=1.0.0
PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/JeffyCN/gstreamer-rockchip.git
PKG_MIRROR_HASH:=3c0ad7a808b60581e41873b9ead3b27be290f1b5457474b4f52a103c62c7d100
PKG_SOURCE_VERSION:=a3c95b61510691ca1b84f84dd8593bd857416691
PKG_RELEASE:=1

PKG_MAINTAINER:=OpenWrt Rockchip port
PKG_LICENSE:=LGPL-2.1
PKG_LICENSE_FILES:=COPYING
PKG_CONFIG_DEPENDS:= \
	CONFIG_GSTREAMER1_ROCKCHIP_RGA \
	CONFIG_GSTREAMER1_ROCKCHIP_KMSSRC

include $(INCLUDE_DIR)/package.mk
include $(INCLUDE_DIR)/meson.mk

define Package/gstreamer1-rockchip
  SECTION:=multimedia
  CATEGORY:=Multimedia
  TITLE:=GStreamer Rockchip hardware codec elements
  DEPENDS:=@aarch64 +gstreamer1 +gst1-plugins-base +rockchip-mpp +GSTREAMER1_ROCKCHIP_RGA:rockchip-rga +GSTREAMER1_ROCKCHIP_KMSSRC:libdrm
endef

define Package/gstreamer1-rockchip/description
  GStreamer elements backed by Rockchip MPP hardware codecs and
  optional RGA 2D acceleration (mppvideodec, mpph264enc, mpph265enc,
  rgavideoconvert, kmssrc).
endef

define Package/gstreamer1-rockchip/config
	if PACKAGE_gstreamer1-rockchip

	config GSTREAMER1_ROCKCHIP_RGA
		bool "Enable RGA video convert element"
		default y

	config GSTREAMER1_ROCKCHIP_KMSSRC
		bool "Enable kmssrc capture element"
		default n

	endif
endef

MESON_ARGS += \
	-Drockchipmpp=enabled \
	-Drga=$(if $(CONFIG_GSTREAMER1_ROCKCHIP_RGA),enabled,disabled) \
	-Dgpu=disabled \
	-Drkximage=disabled \
	-Dkmssrc=$(if $(CONFIG_GSTREAMER1_ROCKCHIP_KMSSRC),enabled,disabled)

define Package/gstreamer1-rockchip/install
	$(INSTALL_DIR) $(1)/usr/lib/gstreamer-1.0
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/gstreamer-1.0/libgst*.so $(1)/usr/lib/gstreamer-1.0/
endef

$(eval $(call BuildPackage,gstreamer1-rockchip))
