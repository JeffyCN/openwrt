# SPDX-License-Identifier: GPL-2.0-only
#
# rockchip-mpp (media process platform userspace)

include $(TOPDIR)/rules.mk

PKG_NAME:=rockchip-mpp
PKG_BUILD_DIR:=$(BUILD_DIR)/rockchip-mpp-1.0.0
PKG_VERSION:=1.0.0
PKG_SDK_SRC:=mpp
PKG_MIRRORS_COMMIT:=9ebca5aec5a79d244b4425c47a422708e1697706
PKG_RELEASE:=1

PKG_MAINTAINER:=OpenWrt Rockchip port
PKG_LICENSE:=Apache-2.0 MIT
PKG_LICENSE_FILES:=LICENSES/Apache-2.0 LICENSES/MIT

include $(INCLUDE_DIR)/package.mk
include ../sdk-src.mk
include $(INCLUDE_DIR)/cmake.mk

define Package/rockchip-mpp
  SECTION:=libs
  CATEGORY:=Libraries
  TITLE:=Rockchip MPP media codec library
  DEPENDS:=@aarch64 +libdrm
endef

define Package/rockchip-mpp/description
  Media Process Platform (MPP) userspace library for Rockchip
  video codec hardware (vdpu/rkvdec/vepu/rkvenc).
endef

CMAKE_OPTIONS += \
	-DBUILD_TEST=ON

# Host cmake 4.x rejects projects declaring cmake_minimum_required below
# 3.5.  Keep the mpp package buildable even if mirrors sources declare an
# older minimum (e.g. historical branches still on 2.8.8).
CMAKE_OPTIONS += -DCMAKE_POLICY_VERSION_MINIMUM=3.5

define Package/rockchip-mpp/install
	$(INSTALL_DIR) $(1)/usr/lib
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/librockchip_mpp.so* $(1)/usr/lib/
	$(INSTALL_DIR) $(1)/usr/bin
	$(CP) $(PKG_INSTALL_DIR)/usr/bin/mpi_dec_test $(1)/usr/bin/
	$(CP) $(PKG_INSTALL_DIR)/usr/bin/mpi_enc_test $(1)/usr/bin/
	$(CP) $(PKG_INSTALL_DIR)/usr/bin/mpi_dec_mt_test $(1)/usr/bin/
	$(CP) $(PKG_INSTALL_DIR)/usr/bin/mpi_dec_multi_test $(1)/usr/bin/
	$(CP) $(PKG_INSTALL_DIR)/usr/bin/mpp_info_test $(1)/usr/bin/
endef

define Build/InstallDev
	$(INSTALL_DIR) $(1)/usr/lib/pkgconfig
	$(INSTALL_DIR) $(1)/usr/include
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/pkgconfig/rockchip_mpp.pc $(1)/usr/lib/pkgconfig/
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/librockchip_mpp.so* $(1)/usr/lib/
	$(CP) $(PKG_INSTALL_DIR)/usr/include/. $(1)/usr/include/
endef

$(eval $(call BuildPackage,rockchip-mpp))
