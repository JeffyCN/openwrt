# SPDX-License-Identifier: GPL-2.0-only
#
# rockchip-rga (librga im2d userspace)

include $(TOPDIR)/rules.mk

PKG_NAME:=rockchip-rga
PKG_BUILD_DIR:=$(BUILD_DIR)/rockchip-rga-sdk
PKG_VERSION:=1.0.0
PKG_SDK_SRC:=linux-rga
PKG_MIRRORS_COMMIT:=57a1067a246c71fa6c9a355d1668884fda155dd5
PKG_RELEASE:=1

PKG_MAINTAINER:=OpenWrt Rockchip port
PKG_LICENSE:=Apache-2.0
PKG_LICENSE_FILES:=COPYING

include $(INCLUDE_DIR)/package.mk
include ../sdk-src.mk
include $(INCLUDE_DIR)/meson.mk

define Package/rockchip-rga
  SECTION:=libs
  CATEGORY:=Libraries
  TITLE:=Rockchip RGA 2D graphics acceleration library (im2d)
  DEPENDS:=@aarch64 +libdrm +libstdcpp
endef

define Package/rockchip-rga/description
  librga im2d API for the Rockchip RGA 2D blitter.
endef

MESON_ARGS += -Dlibdrm=true

# The OpenWrt build drives linux-rga through meson, but the tree also
# ships a CMakeLists.txt; keep the cmake 4.x policy floor set so the
# package stays compatible if built via cmake.mk.
CMAKE_OPTIONS += -DCMAKE_POLICY_VERSION_MINIMUM=3.5

define Package/rockchip-rga/install
	$(INSTALL_DIR) $(1)/usr/lib
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/librga.so* $(1)/usr/lib/
endef

define Build/InstallDev
	$(INSTALL_DIR) $(1)/usr/lib/pkgconfig $(1)/usr/lib
	$(INSTALL_DIR) $(1)/usr/include
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/pkgconfig/*.pc $(1)/usr/lib/pkgconfig/
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/librga.so* $(1)/usr/lib/
	$(CP) $(PKG_INSTALL_DIR)/usr/include/. $(1)/usr/include/
endef

$(eval $(call BuildPackage,rockchip-rga))
