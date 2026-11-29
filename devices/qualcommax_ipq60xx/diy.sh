#!/bin/bash

shopt -s extglob

SHELL_FOLDER=$(dirname $(readlink -f "$0"))

rm -rf package/boot package/firmware/ipq-wifi target/linux/generic target/linux/qualcommax package/firmware/ath11k-firmware package/kernel/mac80211 package/kernel/nat46

git_clone_path 25.12-nss https://github.com/LiBwrt/openwrt-6.x target/linux/generic target/linux/qualcommax package/boot package/firmware/ipq-wifi package/firmware/ath11k-firmware package/kernel/mac80211 package/kernel/nat46

wget -N https://github.com/LiBwrt/LibWrt/raw/refs/heads/25.12-nss/include/image-commands.mk -P include/
wget -N https://github.com/LiBwrt/LibWrt/raw/refs/heads/25.12-nss/config/Config-ipq.in -P config/
wget -N https://github.com/LiBwrt/LibWrt/raw/refs/heads/25.12-nss/Config.in -P ./

rm -rf feeds/kiddin9/shortcut-fe

git clone https://github.com/qosmio/nss-packages.git package/nss-packages
git clone https://github.com/qosmio/sqm-scripts-nss.git package/sqm-scripts-nss

sed -i "/ECM_INTERFACE_RAWIP_ENABLE/d"  package/nss-packages/qca-nss-ecm/Makefile
rm -rf package/nss-packages/nss-userspace-oss

sed -i "s/luci uboot-envtools wpad-openssl/luci uboot-envtools wpad-mbedtls/" target/linux/qualcommax/Makefile

# ==================================================
# 追加：Vantage 主题 + 实时仪表盘
# 2026-11-30：替换掉原来的 luci-app-wolultra（已从 .config 移除）
# 仓库：https://github.com/anothaDev/luci-theme-vantage
# 只拷两个包目录，跳过仓库里的 docs/tests/prototypes/security-tests
# ==================================================
rm -rf package/luci-theme-vantage package/luci-app-vantage
tmpv="$(mktemp -d)"
git clone --depth 1 https://github.com/anothaDev/luci-theme-vantage.git "$tmpv" || exit 1
cp -rf "$tmpv/luci-theme-vantage" package/
cp -rf "$tmpv/luci-app-vantage" package/
rm -rf "$tmpv"
if [ -f package/luci-theme-vantage/Makefile ] && [ -f package/luci-app-vantage/Makefile ]; then
    echo "[OK] Vantage 主题 + 仪表盘已就位"
else
    echo "[FAIL] Vantage 缺失"
    exit 1
fi

# ==================================================
# 精简 Kwrt 自带 DEFAULT_PACKAGES：去掉 upnp / 风扇 / wifi 历史
# （与当前 immortalwrt 那版保持一致；advancedplus/quickstart 等 UI 外壳保留）
# ==================================================
sed -i 's/ luci-app-upnp//' include/target.mk
sed -i 's/ luci-app-fan//' include/target.mk
sed -i 's/ luci-app-wifihistory//' include/target.mk
grep -n "DEFAULT_PACKAGES:=" include/target.mk
