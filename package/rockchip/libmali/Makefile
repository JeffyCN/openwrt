# SPDX-License-Identifier: GPL-2.0-only
#
# libmali (ARM Mali vendor EGL/GLES/OpenCL blob)

include $(TOPDIR)/rules.mk

PKG_NAME:=libmali
PKG_BUILD_DIR:=$(BUILD_DIR)/libmali-1.0.0
PKG_VERSION:=1.0.0
PKG_SDK_SRC:=libmali
PKG_MIRRORS_COMMIT:=4d1814ebc46ddbc3345a985743cc52eb4e5f885d
PKG_SDK_EXCLUDES:=build debian lib/arm-linux-gnueabihf
PKG_RELEASE:=1

PKG_MAINTAINER:=OpenWrt Rockchip port
PKG_LICENSE:=PROPRIETARY
PKG_LICENSE_FILES:=END_USER_LICENCE_AGREEMENT.txt
PKG_CONFIG_DEPENDS:= \
	CONFIG_LIBMALI_GPU \
	CONFIG_LIBMALI_PLATFORM \
	CONFIG_LIBMALI_OPENCL

include $(INCLUDE_DIR)/package.mk
include ../sdk-src.mk
include $(INCLUDE_DIR)/meson.mk

define Package/libmali
  SECTION:=libs
  CATEGORY:=Libraries
  TITLE:=ARM Mali vendor GPU userspace blob (EGL/GLES/CL)
  DEPENDS:=@aarch64 +libdrm +libstdcpp +libpthread
  # libmali and the mesa variants both install libEGL/libGLES/libgbm.
  # CONFLICTS is not passed to apk mkpkg (apk has no conflicts field),
  # so this is enforced by the file-conflict check at image install
  # time: never select a libmesa-* package together with libmali.
endef

define Package/libmali/description
  Vendor libmali GPU blob (bifrost/valhall, rockchip platform)
  with EGL/GLES/OpenCL dispatch, hooks and wrappers. Mirrors Buildroot
  rockchip-mali configuration.
endef

define Package/libmali/config
	if PACKAGE_libmali

	choice
		prompt "Mali GPU architecture"
		default LIBMALI_GPU_VALHALL_G610

		config LIBMALI_GPU_BIFROST_G31
			bool "Bifrost G31 (PX30/RK3326)"

		config LIBMALI_GPU_BIFROST_G52
			bool "Bifrost G52 (RK3566/RK3568/RK3576)"

		config LIBMALI_GPU_VALHALL_G310
			bool "Valhall G310 (RK3572)"

		config LIBMALI_GPU_VALHALL_G610
			bool "Valhall G610 (RK3588)"

		config LIBMALI_GPU_CUSTOM
			bool "Custom GPU name"
	endchoice

	config LIBMALI_GPU
		string
		prompt "Mali GPU meson -Dgpu value" if LIBMALI_GPU_CUSTOM
		default "bifrost-g31" if LIBMALI_GPU_BIFROST_G31
		default "bifrost-g52" if LIBMALI_GPU_BIFROST_G52
		default "valhall-g310" if LIBMALI_GPU_VALHALL_G310
		default "valhall-g610" if LIBMALI_GPU_VALHALL_G610
		default "valhall-g610"

	config LIBMALI_PLATFORM
		string "Mali platform"
		default "rk"
		help
		  Meson -Dplatform value (e.g. rk, gles, cl, nocl, or empty).

	config LIBMALI_OPENCL
		bool "Use OpenCL ICD mode (requires ocl-icd loader)"
		default n
		help
		  When enabled, libmali installs libMaliOpenCL.so and
		  /etc/OpenCL/vendors/mali.icd for use with an OpenCL ICD
		  loader. Disable to provide libOpenCL.so directly.

	endif
endef

LIBMALI_GPU_VAL:=$(call qstrip,$(CONFIG_LIBMALI_GPU))
LIBMALI_PLATFORM_VAL:=$(call qstrip,$(CONFIG_LIBMALI_PLATFORM))

EXTRA_LDFLAGS += -L$(STAGING_DIR)/usr/lib

MESON_ARGS += \
	-Dgpu=$(if $(LIBMALI_GPU_VAL),$(LIBMALI_GPU_VAL),valhall-g610) \
	-Dplatform=$(LIBMALI_PLATFORM_VAL) \
	-Dopencl-icd=$(if $(CONFIG_LIBMALI_OPENCL),true,false)

define Package/libmali/install
	$(INSTALL_DIR) $(1)/usr/lib
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/*.so* $(1)/usr/lib/
	if [ -d "$(PKG_INSTALL_DIR)/etc/OpenCL/vendors" ]; then \
		$(INSTALL_DIR) $(1)/etc/OpenCL/vendors; \
		$(CP) $(PKG_INSTALL_DIR)/etc/OpenCL/vendors/*.icd $(1)/etc/OpenCL/vendors/; \
	fi
	if [ -d "$(PKG_INSTALL_DIR)/etc/profile.d" ]; then \
		$(INSTALL_DIR) $(1)/etc/profile.d; \
		$(CP) $(PKG_INSTALL_DIR)/etc/profile.d/*.sh $(1)/etc/profile.d/; \
	fi
endef

# Install pkg-config files (egl, glesv2, glesv1_cm, gbm) so that other
# packages (e.g. gst1-plugins-base, weston) can find the vendor EGL/GLES.
define Build/InstallDev
	$(INSTALL_DIR) $(1)/usr/lib/pkgconfig
	$(INSTALL_DIR) $(1)/usr/include
	$(INSTALL_DIR) $(1)/usr/lib
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/. $(1)/usr/lib/
	$(CP) $(PKG_BUILD_DIR)/include/. $(1)/usr/include/
	GBM_HDR="$$$$(ls -1 $(PKG_BUILD_DIR)/include/GBM/*/gbm.h 2>/dev/null | sort -V | tail -n 1)"; \
	if [ -n "$$$$GBM_HDR" ]; then \
		$(INSTALL_DATA) "$$$$GBM_HDR" $(1)/usr/include/gbm.h; \
	fi
	for pc in egl glesv2 glesv1_cm gbm mali; do \
		[ -f "$(PKG_BUILD_DIR)/openwrt-build/meson-private/$$$$pc.pc" ] && \
			$(INSTALL_DATA) "$(PKG_BUILD_DIR)/openwrt-build/meson-private/$$$$pc.pc" \
				"$(1)/usr/lib/pkgconfig/$$$$pc.pc"; \
	done; true
endef

$(eval $(call BuildPackage,libmali))
