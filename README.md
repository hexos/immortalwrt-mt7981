[定制教程](https://xiabee.eu.org/customize.html) | [刷写教程](https://xiabee.eu.org/install.html)

<div align=center>
<img src="tr3000.png" height=200px align="center">
</div>

---

## immortalwrt 源码

编译自 [immortalwrt 主线](https://github.com/immortalwrt/immortalwrt) 的 `master` 分支（SNAPSHOT，Linux 6.18，apk 包管理器），支持 Cudy TR3000 128M / 256M 以及 U-Boot 大分区设备。

> 本仓库原先基于 `padavanonly/immortalwrt-mt798x-6.6`，现已适配 immortalwrt 主线。主线使用 mt76 无线驱动与 apk 包管理器，原厂 MTK 私有组件（`luci-app-mtwifi-cfg`、`luci-app-turboacc-mtk`、`luci-app-eqos-mtk`、`kmod-mediatek_hnat`、`wrtbwmon` 等）在主线中并不存在，已从配置中移除；无线由 mt76（`kmod-mt7915e`）驱动，转发加速请在 LuCI 的「网络 → 防火墙 → 软件流量分载」中开启。

---

## 设备与配置文件

| 工作流选项 | 目标设备（profile） | 说明 |
| --- | --- | --- |
| `256M` | `cudy_tr3000-256mb-v1` | 256M 闪存，UBI 布局，产物为 `*sysupgrade.bin` |
| `128M` | `cudy_tr3000-v1` | 128M 闪存，原厂 U-Boot + 64M UBI，产物为 `*sysupgrade.bin` |
| `128M-Ubootmod` | `cudy_tr3000-v1-ubootmod` | 128M 闪存 + OpenWrt U-Boot (FIT) 布局，122M UBI，产物为 `*sysupgrade.itb` |

三个配置文件 `config/256m.config`、`config/128m.config`、`config/128muboot.config` 均由主线源码的 `make defconfig` 生成，工作流在编译前会再次执行 `make defconfig` 以保证与上游同步。

---

## 大分区 ubootmod 固件

主线 `cudy_tr3000-v1-ubootmod` 为 OpenWrt U-Boot (FIT) 布局：UBI 分区 122MB，`bootargs` 为 `root=/dev/fit0`，镜像为 `sysupgrade.itb`。

因此它需要搭配支持 FIT 的 U-Boot，例如使用 [bl-mt798x-dhcpd](https://github.com/weekdaycare/bl-mt798x-dhcpd) 以 `VARIANT=ubootmod` 构建：

```sh
SOC=mt7981 BOARD=cudy_tr3000-v1 VERSION=2025 MULTI_LAYOUT=1 VARIANT=ubootmod ./build.sh
```

> 本仓库的 `798x-UBOOT` 工作流默认构建的是通用（非 FIT）U-Boot，未设置 `VARIANT`，与上述大分区固件不通用。旧版仓库的 112M 分区固件与主线 122M FIT 固件同样不通用，升级前请先备份全部 flash 分区。

---

## USB 供电控制

主线 DTS 中 USB VBUS 由 `regulator-fixed`（`usb_vbus`，`regulator-boot-on`）常开供电，不再导出 `modem_power` GPIO，旧版的

```bash
echo 0 > /sys/class/gpio/modem_power/value
```

方式在主线固件上不再适用。

---

## 第三方软件包

- [momo](https://github.com/nikkinikki-org/OpenWrt-momo)：基于 sing-box 的 nftables 透明代理（含 `momo` / `luci-app-momo`）
- [MosDNS](https://github.com/sbwml/luci-app-mosdns) v5：DNS 分流 / 缓存（含 `mosdns` / `luci-app-mosdns` / `geo2txt` / `v2ray-geoip` / `v2ray-geosite`）
- [Bandix](https://github.com/timsaya/luci-app-bandix)
- [luci-theme-aurora](https://github.com/eamonxg/luci-theme-aurora)
- [luci-app-aurora-config](https://github.com/eamonxg/luci-app-aurora-config)
- luci-app-ttyd
- luci-app-upnp
- kmod-usb-net-cdc-ether
- kmod-usb-net-rndis
- kmod-mtd-rw
- luci-app-ksmbd / ksmbd-server / ksmbd-hotplug / ksmbd-avahi-service（SMB 网络共享）
- luci-app-diskman（磁盘分区 / 挂载管理，含 btrfs-progs / lsblk）

---

## USB / 移动硬盘 / 网络共享

移植自 [aini10000na/Cudy-tr3000-v1-immortalwrt-mt798x](https://github.com/aini10000na/Cudy-tr3000-v1-immortalwrt-mt798x)，并在三个 config 中启用：

- **USB 主机控制器与工具**：`kmod-usb-core` / `kmod-usb2` / `kmod-usb3` / `kmod-usb-xhci-hcd` / `kmod-usb-xhci-mtk` / `kmod-usb-ohci` / `kmod-usb-uhci`、`usbutils`、`usb-modeswitch`
- **移动硬盘 / USB 存储**：`kmod-usb-storage` / `kmod-usb-storage-uas` / `kmod-usb-storage-extras`、`kmod-scsi-core`、`block-mount`、`automount`、`luci-app-diskman`；文件系统支持 `ext4` / `vfat` / `msdos` / `exfat` / `ntfs` / `ntfs3` / `btrfs` / `f2fs` / `nfs`，配套 `e2fsprogs` / `ntfs3-mount` / `lsblk`
- **usb-net 网络共享**：`kmod-usb-net`、`kmod-usb-net-cdc-ether`、`kmod-usb-net-rndis`（手机 USB 网络共享），并补充主流 USB 网卡驱动 `rtl8152` / `asix-ax88179` / `cdc-ncm` / `huawei-cdc-ncm` / `ipheth` / `qmi-wwan` / `cdc-mbim`
- **ksmbd 网络文件共享（SMB）**：`ksmbd-server` / `ksmbd-hotplug` / `ksmbd-avahi-service` / `kmod-fs-ksmbd` / `luci-app-ksmbd`

> 128M 闪存（原厂 64M UBI 布局）同时容纳 momo、MosDNS、ksmbd、diskman 与 GeoIP/GeoSite 数据可能偏紧，建议优先在 `128M-Ubootmod`（122M）或 `256M` 上使用。

> 代理方案已由 OpenClash 切换为 momo + MosDNS，第三方源码克隆到 `package/custom/`，并在 `diy-part2.sh` 中移除官方 feeds 里的同名旧包以避免冲突。USB 供电控制见上文。

---

## 内核特性

- **BBRv3**：移植自 [hexos/87-7.3](https://github.com/hexos/87-7.3) 的 BBRv3 补丁集，按 `KERNEL_PATCHVER` 匹配后放入 `target/linux/generic/backport-<版本>/`，编译出的 `kmod-tcp-bbr` 即为 BBRv3（若内核版本暂无对应补丁集则自动回退到内核自带 BBR v1）。补丁位于 `patches/bbrv3/kernel-<版本>/bbr3/`。
- **内核调试信息 + BTF + eBPF / CGROUP / XDP**（`Global build settings → Kernel build options`，三个 config 均已设置）：

  ```
  # CONFIG_KERNEL_DEBUG_INFO_REDUCED is not set
  CONFIG_KERNEL_DEBUG_INFO=y
  CONFIG_KERNEL_DEBUG_INFO_BTF=y
  CONFIG_KERNEL_DEBUG_INFO_BTF_MODULES=y
  CONFIG_KERNEL_BPF_EVENTS=y
  CONFIG_KERNEL_CGROUPS=y
  CONFIG_KERNEL_CGROUP_BPF=y
  CONFIG_KERNEL_XDP_SOCKETS=y
  ```

  > `DEBUG_INFO_BTF` 依赖 `DEBUG_INFO=y` 且必须关闭 `DEBUG_INFO_REDUCED`，否则 BTF 选项不出现、也不会生成 `.BTF` section。

---

## SSH 连接 Action

可以通过 ssh 连接到 Action 工作流来配置 `menuconfig` 。

手动运行 `ImmortalWrt Builder`，选择单个设备（不能选 `all`），并勾选 SSH 选项。
工作流使用 Upterm 公共中继提供 SSH 会话，仅允许使用触发者 GitHub 账号上的 SSH 公钥连接。
在 `SSH connection to Menuconfig` 步骤的日志中找到 SSH 连接命令；连接后执行：

```sh
cd /workdir/openwrt
make menuconfig
# 保存并退出 menuconfig 后，通知工作流继续推送配置和编译：
touch "$GITHUB_WORKSPACE/continue"
```

SSH 步骤最多运行 15 分钟，请在超时前保存配置并创建 `continue` 文件；直接取消运行或超时会跳过配置推送。
如果不显示连接命令，可在 GitHub 的 Re-run jobs 中勾选 Enable debug logging，
检查 Upterm 启动日志及到 `uptermd.upterm.dev` 的连接情况。

---

## 编译注意事项

GitHub Actions 存储有限，大型软件包（如 sing-box 或 alist）建议使用预编译方式，而不是源码编译，即在编译过程中加入已经编译好现成软件包。否则你应该会碰到超长编译时间 + 超出 Action 储存。示例：

```sh
# 创建存储二进制文件的目录
BIN_DIR="$GITHUB_WORKSPACE/openwrt/files/usr/bin"
mkdir -p "$BIN_DIR"

# -------- 下载并解压 xray-core ARM64 -------
echo "Downloading xray-core..."
curl -L -o xray.zip https://github.com/XTLS/Xray-core/releases/download/v25.10.15/Xray-linux-arm64-v8a.zip
unzip -o xray.zip -d "$BIN_DIR"
chmod +x "$BIN_DIR/xray"
rm xray.zip

# -------- 下载并解压 sing-box ARM64 -------
echo "Downloading sing-box..."
curl -L -o sing-box.tar.gz https://github.com/SagerNet/sing-box/releases/download/v1.12.12/sing-box-1.12.12-linux-arm64.tar.gz
TMP_DIR=$(mktemp -d)
tar -xzf sing-box.tar.gz -C "$TMP_DIR"
mv "$TMP_DIR"/sing-box-1.12.12-linux-arm64/sing-box "$BIN_DIR"/sing-box
chmod +x "$BIN_DIR/sing-box"
rm -rf "$TMP_DIR"
rm sing-box.tar.gz
```

主线固件使用 `apk` 包管理器，安装软件包请使用 `apk add <包名>`（旧版本的 `opkg install` 已不再适用）。

---

## Credits

- [immortalwrt](https://github.com/immortalwrt/immortalwrt)
- [bl-mt798x-dhcpd](https://github.com/weekdaycare/bl-mt798x-dhcpd)
- [bl-mt798x](https://github.com/hanwckf/bl-mt798x)
- [immortalwrt-mt798x](https://github.com/padavanonly/immortalwrt-mt798x-6.6)
- [P3TERX](https://github.com/P3TERX)
- [Microsoft Azure](https://azure.microsoft.com)
- [GitHub Actions](https://github.com/features/actions)
- [OpenWrt](https://github.com/openwrt/openwrt)
- [coolsnowwolf/lede](https://github.com/coolsnowwolf/lede)
- [Mikubill/transfer](https://github.com/Mikubill/transfer)
- [softprops/action-gh-release](https://github.com/softprops/action-gh-release)
- [Mattraks/delete-workflow-runs](https://github.com/Mattraks/delete-workflow-runs)
- [dev-drprasad/delete-older-releases](https://github.com/dev-drprasad/delete-older-releases)
- [peter-evans/repository-dispatch](https://github.com/peter-evans/repository-dispatch)

---

## License

[MIT](https://github.com/P3TERX/Actions-OpenWrt/blob/main/LICENSE) © [**P3TERX**](https://p3terx.com)
