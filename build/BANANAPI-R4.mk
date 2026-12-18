# BANANAPI-R4: vanilla OpenWrt 24.10 + open-source mt76 driver
ROOTFS_PLATFORM_COMPONENTS += platform/BANANAPI-R4
OVS_PACKAGE_VER := $(shell sed -n '/^ovs_version/{s/^.*=//p;q}' $(TOPDIR)/feeds/packages/net/openvswitch/openvswitch.mk)
