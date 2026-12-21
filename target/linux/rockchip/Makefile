# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

BOARD:=rockchip
BOARDNAME:=Rockchip
FEATURES:=ext4 audio usb usbgadget display gpio fpu pci pcie rootfs-part boot-part squashfs
SUBTARGETS:=armv8

KERNEL_PATCHVER:=6.12

define Target/Description
	Build firmware image for Rockchip SoC devices.
endef

include $(INCLUDE_DIR)/target.mk

DEFAULT_PACKAGES += uboot-envtools partx-utils e2fsprogs mkf2fs kmod-gpio-button-hotplug

# This tree builds a rootfs-only Rockchip target whose boot partition
# carries the vendor kernel with every needed driver built in: no kernel
# modules are shipped, so the rootfs works with any kernel version, and
# the router/firewall packages are not needed on a DUT.
DEFAULT_PACKAGES := $(filter-out firewall4 ppp ppp-mod-pppoe nftables odhcpd-ipv6only kmod-gpio-button-hotplug,$(DEFAULT_PACKAGES))

KERNELNAME:=Image dtbs

$(eval $(call BuildTarget))
