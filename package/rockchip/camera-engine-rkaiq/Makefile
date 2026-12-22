# SPDX-License-Identifier: GPL-2.0-only
#
# camera-engine-rkaiq (Rockchip ISP 3A engine)

include $(TOPDIR)/rules.mk

PKG_NAME:=camera-engine-rkaiq
PKG_BUILD_DIR:=$(BUILD_DIR)/camera_engine_rkaiq
PKG_VERSION:=1.0
PKG_SDK_SRC:=camera_engine_rkaiq
PKG_MIRRORS_COMMIT:=bd19d1ee0d4c21945f156f75a8eb1cdafed2777a
PKG_SDK_EXCLUDES:=IspFec
PKG_RELEASE:=1

PKG_MAINTAINER:=OpenWrt Rockchip port
PKG_LICENSE:=Apache-2.0 MIT
PKG_LICENSE_FILES:=NOTICE
PKG_CONFIG_DEPENDS:= \
	CONFIG_RKAIQ_TARGET_SOC \
	CONFIG_RKAIQ_ISP_HW_VERSION \
	CONFIG_RKAIQ_IQ_SUBDIRS \
	CONFIG_RKAIQ_CAMGROUP \
	CONFIG_RKAIQ_ENABLE_3A_SERVICE

include $(INCLUDE_DIR)/package.mk
include ../sdk-src.mk
include $(INCLUDE_DIR)/cmake.mk

TARGET_CFLAGS += -D_LARGEFILE_SOURCE -D_LARGEFILE64_SOURCE -D_FILE_OFFSET_BITS=64 -Wno-error -Wno-calloc-transposed-args -Wno-dangling-pointer -Wno-incompatible-pointer-types -Wno-implicit-function-declaration -Wno-int-conversion -Wno-enum-int-mismatch -Wno-return-mismatch
TARGET_CXXFLAGS += -D_LARGEFILE_SOURCE -D_LARGEFILE64_SOURCE -D_FILE_OFFSET_BITS=64 -Wno-error -Wno-calloc-transposed-args -Wno-dangling-pointer -Wno-stringop-overflow -Wno-template-id-cdtor -Wno-deprecated-copy -Wno-class-memaccess -Wno-narrowing -Wno-attributes -Wno-deprecated-declarations

define Package/camera-engine-rkaiq
  SECTION:=libs
  CATEGORY:=Libraries
  TITLE:=Rockchip ISP 3A camera engine (librkaiq + servers)
  DEPENDS:=@aarch64 +libdrm +libstdcpp
endef

define Package/camera-engine-rkaiq/description
  Rockchip camera engine: librkaiq 3A library, rkaiq_3A_server and
  rkaiq_tool_server, plus SoC-matched ISP tuning (iqfiles). Mirrors
  Buildroot camera-engine-rkaiq configuration.
endef

define Package/camera-engine-rkaiq/config
	if PACKAGE_camera-engine-rkaiq

	choice
		prompt "Target Rockchip SoC ISP generation"
		default RKAIQ_SOC_RK3588

		config RKAIQ_SOC_RK356X
			bool "RK3566 / RK3568 (ISP v21)"

		config RKAIQ_SOC_RK3572
			bool "RK3572 (ISP v351s)"

		config RKAIQ_SOC_RK3576
			bool "RK3576 (ISP v39)"

		config RKAIQ_SOC_RK3588
			bool "RK3588 (ISP v30)"

		config RKAIQ_SOC_CUSTOM
			bool "Custom SoC / ISP parameters"
	endchoice

	config RKAIQ_TARGET_SOC
		string
		prompt "CMake RKAIQ_TARGET_SOC" if RKAIQ_SOC_CUSTOM
		default "rk356x" if RKAIQ_SOC_RK356X
		default "rk3572" if RKAIQ_SOC_RK3572
		default "rk3576" if RKAIQ_SOC_RK3576
		default "rk3588"

	config RKAIQ_ISP_HW_VERSION
		string
		prompt "CMake ISP_HW_VERSION define" if RKAIQ_SOC_CUSTOM
		default "-DISP_HW_V21" if RKAIQ_SOC_RK356X
		default "-DISP_HW_V351s" if RKAIQ_SOC_RK3572
		default "-DISP_HW_V39" if RKAIQ_SOC_RK3576
		default "-DISP_HW_V30"

	config RKAIQ_IQ_SUBDIRS
		string
		prompt "IQ JSON subdirectories (space-separated fallback list)" if RKAIQ_SOC_CUSTOM
		default "isp21" if RKAIQ_SOC_RK356X
		default "isp351s/common isp35/common" if RKAIQ_SOC_RK3572
		default "isp39" if RKAIQ_SOC_RK3576
		default "isp3x"

	config RKAIQ_CAMGROUP
		bool "Enable RKAIQ multi-camera group (camgroup)"
		default n if RKAIQ_SOC_RK356X
		default y

	config RKAIQ_ENABLE_3A_SERVICE
		bool "Install and enable rkaiq_3A procd init service"
		default y

	endif
endef

RKAIQ_SOC_NAME:=$(call qstrip,$(CONFIG_RKAIQ_TARGET_SOC))
RKAIQ_ISP_HW_VER:=$(call qstrip,$(CONFIG_RKAIQ_ISP_HW_VERSION))
RKAIQ_IQ_SUBDIRS:=$(call qstrip,$(CONFIG_RKAIQ_IQ_SUBDIRS))
RKAIQ_CAMGROUP:=$(if $(CONFIG_RKAIQ_CAMGROUP),-DRKAIQ_ENABLE_CAMGROUP=TRUE,)

# CMake >= 4.x resolves non-absolute FILEPATH cache entries (both ':' and
# bare '$(TARGET_CROSS)strip') against build_dir, failing POST_BUILD strip.
CMAKE_OPTIONS += \
	-DBUILDROOT_BUILD_PROJECT=TRUE \
	-DARCH=aarch64 \
	-DISP_HW_VERSION=$(RKAIQ_ISP_HW_VER) \
	-DCMAKE_BUILD_TYPE=MinSizeRel \
	-DCMAKE_STRIP="$(call cmake_tool,$(TARGET_CROSS)strip)" \
	-DRKAIQ_TARGET_SOC=$(RKAIQ_SOC_NAME) \
	$(RKAIQ_CAMGROUP) \
	-DCMAKE_POLICY_VERSION_MINIMUM=3.5

define Package/camera-engine-rkaiq/install
	$(INSTALL_DIR) $(1)/usr/lib
	$(CP) $(PKG_INSTALL_DIR)/usr/lib/librkaiq.so* $(1)/usr/lib/
	$(INSTALL_DIR) $(1)/usr/bin
	$(FIND) $(PKG_INSTALL_DIR)/usr/bin -maxdepth 1 -type f -exec $(INSTALL_BIN) {} $(1)/usr/bin/ \;
	$(INSTALL_DIR) $(1)/etc/iqfiles
	iq_copied=0; \
	for d in $(RKAIQ_IQ_SUBDIRS); do \
		if [ -d "$(PKG_BUILD_DIR)/rkaiq/iqfiles/$$$$d" ]; then \
			set -- "$(PKG_BUILD_DIR)/rkaiq/iqfiles/$$$$d"/*.json; \
			if [ -f "$$$$1" ]; then \
				$(INSTALL_DATA) "$$$$@" $(1)/etc/iqfiles/; \
				iq_copied=1; \
				break; \
			fi; \
		fi; \
	done; \
	[ "$$$$iq_copied" = "1" ] || { echo "ERROR: no IQ json files found for $(RKAIQ_IQ_SUBDIRS)" >&2; exit 1; }
ifeq ($(CONFIG_RKAIQ_ENABLE_3A_SERVICE),y)
	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/rkaiq_3A.init $(1)/etc/init.d/rkaiq_3A
endif
endef

define Rockchip/PrepareSource
	$(SED) 's/ -static//g' $(PKG_BUILD_DIR)/rkaiq/tools/j2s4b/CMakeLists.txt
	$(SED) 's/xxd -i j2s_code2bin\.bin j2s_code2bin\.h/xxd -i j2s_code2bin.bin > j2s_code2bin.h/g' $(PKG_BUILD_DIR)/rkaiq/iq_parser_v2/CMakeLists.txt
	$(SED) 's/xxd -iu \.j2s_template\.json \.j2s_template_json\.h/xxd -i .j2s_template.json > .j2s_template_json.h/g' $(PKG_BUILD_DIR)/rkaiq/tools/iq_check/script/dump_template.sh
	grep -q '<cstdio>' $(PKG_BUILD_DIR)/rkaiq/ipc_server/MessageParser.cpp || $(SED) 's|#include "MessageParser.hpp"|#include "MessageParser.hpp"\n#include <cstdio>|' $(PKG_BUILD_DIR)/rkaiq/ipc_server/MessageParser.cpp
endef
Hooks/Prepare/Post += Rockchip/PrepareSource

$(eval $(call BuildPackage,camera-engine-rkaiq))
