#!/bin/bash

shopt -s extglob

SHELL_FOLDER=$(dirname $(readlink -f "$0"))

rm -rf package/boot package/firmware/ipq-wifi target/linux/generic target/linux/qualcommax package/firmware/ath11k-firmware package/kernel/mac80211 package/kernel/nat46

git_clone_path 25.12-nss https://github.com/LiBwrt/openwrt-6.x target/linux/generic target/linux/qualcommax package/boot package/firmware/ipq-wifi package/firmware/ath11k-firmware package/kernel/mac80211 package/kernel/nat46

wget -N https://github.com/LiBwrt/LibWrt/raw/refs/heads/25.12-nss/include/image-commands.mk -P include/
wget -N https://github.com/LiBwrt/LibWrt/raw/refs/heads/25.12-nss/config/Config-ipq.in -P config/
wget -N https://github.com/LiBwrt/LibWrt/raw/refs/heads/25.12-nss/Config.in -P ./

rm -rf feeds/kiddin9/shortcut-fe

# 2026-11-30：nss-packages 从 qosmio 换成 laipeng668 的 NSS-LibWrt 分支
# 原因：qosmio 版停更一年，qca-nss-ecm 的 nf_conntrack_* 接口与内核 6.12.118 不兼容，
#       编译报 "passing argument 2 of 'nf_conntrack_register_notifier' from incompatible pointer type"
# laipeng668 的 f9cb6823 提交明确修复了 "build with kernel 6.12.114+"
git clone -b NSS-LibWrt https://github.com/laipeng668/nss-packages.git package/nss-packages
git clone https://github.com/qosmio/sqm-scripts-nss.git package/sqm-scripts-nss

sed -i "/ECM_INTERFACE_RAWIP_ENABLE/d"  package/nss-packages/qca-nss-ecm/Makefile
rm -rf package/nss-packages/nss-userspace-oss

sed -i "s/luci uboot-envtools wpad-openssl/luci uboot-envtools wpad-mbedtls/" target/linux/qualcommax/Makefile

# ==================================================
# Vantage 主题 + 仪表盘：不需要手动 clone
# Kwrt 的 kiddin9 feed 已自带（实测 dl.openwrt.ai 的 kiddin9/Packages.gz 里有）：
#   luci-theme-vantage / luci-app-vantage / luci-app-vantage-aps / luci-app-vantage-traffic
# 只要 devices/*/.config 里开 CONFIG_PACKAGE_luci-theme-vantage=y 和 luci-app-vantage=y 即可。
# 2026-11-30 更正：之前误以为 feed 里没有，去 anothaDev 仓库 clone，会和 feed 同名包冲突。
# ==================================================

# ==================================================
# 精简 Kwrt 自带 DEFAULT_PACKAGES：去掉 upnp / 风扇 / wifi 历史
# （与当前 immortalwrt 那版保持一致；advancedplus/quickstart 等 UI 外壳保留）
# ==================================================
sed -i 's/ luci-app-upnp//' include/target.mk
sed -i 's/ luci-app-fan//' include/target.mk
sed -i 's/ luci-app-wifihistory//' include/target.mk
grep -n "DEFAULT_PACKAGES:=" include/target.mk
