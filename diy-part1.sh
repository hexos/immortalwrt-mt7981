#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part1.sh
# Description: OpenWrt DIY script part 1 (Before Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Uncomment a feed source
#sed -i 's/^#\(.*helloworld\)/\1/' feeds.conf.default

# Add a feed source
#echo 'src-git helloworld https://github.com/fw876/helloworld' >>feeds.conf.default
#echo 'src-git passwall https://github.com/xiaorouji/openwrt-passwall' >>feeds.conf.default

# Clone third-party packages into OpenWrt tree (before feeds update/install)
git clone https://github.com/eamonxg/luci-theme-aurora package/luci-theme-aurora
git clone https://github.com/eamonxg/luci-app-aurora-config package/luci-app-aurora-config
git clone https://github.com/timsaya/luci-app-bandix package/luci-app-bandix
git clone https://github.com/timsaya/openwrt-bandix package/openwrt-bandix

# ---------------------------------------------------------------------------
# 透明代理 + DNS 分流（移植自 hexos/87-7.3 的 feeds/package-sources.conf）
# 直接克隆到 package/custom/，避免与官方 feeds 同名包冲突（冲突包在 diy-part2.sh 移除）
# ---------------------------------------------------------------------------
mkdir -p package/custom

# momo 透明代理（基于 sing-box 的 nftables 透明代理，含 momo + luci-app-momo）
git clone --depth 1 https://github.com/nikkinikki-org/OpenWrt-momo.git package/custom/momo

# MosDNS（DNS 分流 / 缓存，含 mosdns + luci-app-mosdns + geo2txt）
git clone --depth 1 -b v5 https://github.com/sbwml/luci-app-mosdns.git package/custom/mosdns

# GeoIP / GeoSite 数据包（提供 v2ray-geoip / v2ray-geosite，覆盖官方旧版）
git clone --depth 1 https://github.com/sbwml/v2ray-geodata.git package/custom/v2ray-geodata
