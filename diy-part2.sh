#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Modify default IP
#sed -i 's/192.168.1.1/192.168.50.5/g' package/base-files/files/bin/config_generate

# Modify default theme
#sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile

# Modify hostname
#sed -i 's/OpenWrt/P3TERX-Router/g' package/base-files/files/bin/config_generate

# 临时解决Rust问题
sed -i 's/ci-llvm=true/ci-llvm=false/g' feeds/packages/lang/rust/Makefile

# add date in output file name
sed -i -e '/^IMG_PREFIX:=/i BUILD_DATE := $(shell date +%Y%m%d)' \
       -e '/^IMG_PREFIX:=/ s/\($(SUBTARGET)\)/\1-$(BUILD_DATE)/' include/image.mk

# set ubi to 122M
# sed -i 's/reg = <0x5c0000 0x7000000>;/reg = <0x5c0000 0x7a40000>;/' target/linux/mediatek/dts/mt7981b-cudy-tr3000-v1-ubootmod.dts

# ---------------------------------------------------------------------------
# 移除官方 feeds 中与 package/custom 第三方源码同名的包，避免 Kconfig 重复定义
# （mosdns / geodata 由 sbwml 源码包提供，见 diy-part1.sh）
# ---------------------------------------------------------------------------
for pkg in mosdns luci-app-mosdns v2ray-geodata v2ray-geoip v2ray-geosite; do
  for base in feeds/packages/net feeds/luci/applications package/feeds/packages package/feeds/luci; do
    if [ -e "$base/$pkg" ] || [ -L "$base/$pkg" ]; then
      rm -rf "$base/$pkg"
    fi
  done
  # 兜底：按 Makefile 中的 PKG_NAME / define Package 扫描删除
  for root in feeds package/feeds; do
    [ -d "$root" ] || continue
    while IFS= read -r -d '' mf; do
      if grep -Eq "^(PKG_NAME:=${pkg}|define Package/${pkg}([[:space:]/]|$))" "$mf"; then
        rm -rf "$(dirname "$mf")"
      fi
    done < <(find "$root" -name Makefile -type f -print0)
  done
done

# ---------------------------------------------------------------------------
# 部署 BBRv3 内核补丁（移植自 hexos/87-7.3 的 patches/kernel/bbrv3）
# 按 target/linux/mediatek/Makefile 的 KERNEL_PATCHVER 选择对应补丁集，
# 放入 target/linux/generic/backport-<KERNEL_PATCHVER>/ 供编译期自动应用。
# ---------------------------------------------------------------------------
kernel_patchver="$(awk -F ':=' '/^KERNEL_PATCHVER:=/ { gsub(/[[:space:]]/, "", $2); print $2; exit }' target/linux/mediatek/Makefile)"
bbrv3_src="$GITHUB_WORKSPACE/patches/bbrv3/kernel-$kernel_patchver/bbr3"
if [ -n "$kernel_patchver" ] && [ -d "$bbrv3_src" ]; then
  backport_dir="target/linux/generic/backport-$kernel_patchver"
  if [ -d "$backport_dir" ]; then
    patch_count="$(find "$bbrv3_src" -maxdepth 1 -type f -name '*.patch' | wc -l | tr -d '[:space:]')"
    find "$bbrv3_src" -maxdepth 1 -type f -name '*.patch' -exec cp {} "$backport_dir/" \;
    echo "BBRv3: 已部署 $patch_count 个补丁到 $backport_dir (linux $kernel_patchver)"
  else
    echo "BBRv3: 未找到 backport 目录 $backport_dir，跳过"
  fi
else
  echo "BBRv3: 内核 $kernel_patchver 暂无对应补丁集，回退到内核自带 BBR v1"
fi
