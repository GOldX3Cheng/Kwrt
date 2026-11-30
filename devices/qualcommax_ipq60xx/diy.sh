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
# Vantage 主题 + 仪表盘
# Kwrt 的 kiddin9 feed 已自带（luci-theme-vantage / luci-app-vantage
# / luci-app-vantage-aps / luci-app-vantage-traffic 共 4 个包），
# 不需要 clone，只要 devices/*/.config 里开 CONFIG_PACKAGE_luci-theme-vantage=y 即可。
# 2026-11-30 更正：之前误以为 feed 里没有，去 anothaDev 仓库 clone，会和 feed 同名包冲突。
# ==================================================

# --------------------------------------------------
# 给 Vantage 的 insight.js 打补丁：排除虚拟接口的误报
# usb0（USB CDC-NCM）固定报 duplex=half、speed=425Mb/s，
# 原版会把上行链路判成「半双工」和「链路较慢」并一直告警，
# 但这两个值只是 USB gadget 驱动的默认填充，链路实测零错误。
# 加排除条件后只对真实物理网卡告警（lan1/eth 真出问题照样报）。
# --------------------------------------------------
VJS=$(find feeds package -name insight.js -path "*vantage*" 2>/dev/null | head -1)
if [ -n "$VJS" ] && [ -f "$VJS" ]; then
    sed -i "s/up\.speed\.duplex==='half')/up.speed.duplex==='half'\&\&!\/^(usb|tun|tap|wg|docker|veth|dummy)\/.test(up.dev))/" "$VJS"
    sed -i "s/up\.speed\.mbps>=up\.linkMax))/up.speed.mbps>=up.linkMax)\&\&!\/^(usb|tun|tap|wg|docker|veth|dummy)\/.test(up.dev))/" "$VJS"
    NVJS=$(grep -o "test(up.dev)" "$VJS" | wc -l)
    if [ "$NVJS" -ge 2 ]; then
        echo "[OK] Vantage insight.js 补丁已应用（$NVJS 处排除虚拟接口）"
    else
        echo "[WARN] Vantage insight.js 只命中 $NVJS 处，预期 2 处"
        echo "       文件：$VJS"
        grep -o "up\.speed[^)]*)" "$VJS" | head -5 | sed 's/^/       /'
    fi
else
    echo "[SKIP] 未找到 insight.js（Vantage 可能没编进固件）"
fi

# ==================================================
# 精简 Kwrt 自带 DEFAULT_PACKAGES：去掉 upnp / 风扇 / wifi 历史
# （与当前 immortalwrt 那版保持一致；advancedplus/quickstart 等 UI 外壳保留）
# ==================================================
sed -i 's/ luci-app-upnp//' include/target.mk
sed -i 's/ luci-app-fan//' include/target.mk
sed -i 's/ luci-app-wifihistory//' include/target.mk
grep -n "DEFAULT_PACKAGES:=" include/target.mk
