# 02. SD 卡安装 OpenWrt（保留 Android 双系统）

本章记录如何使用 [dikeckaan/mu300-linux](https://github.com/dikeckaan/mu300-linux) 将 `openwrt-luci`（厂商 `5.4` 内核）安装到 64GB SD 卡上，并完成防火墙修复与联网验收。

## 1. 准备与校验

1. 下载目标版本的 `mu300-linux` Release 资源（例如 `openwrt-luci` rootfs 与 kernel 包），用官方 `SHA256SUMS` 逐项校验。
2. 提前确认 SD 卡内无重要数据（安装会将其格式化为 `ext4`，卷标 `mu300sd`）。
3. 先跑官方只读检查（`./install.sh --check` 或 `.\install.ps1 -Check`），确认：
   - 识别到 `mu300` / `f50` 与当前 Android 槽位（通常为 `_a`）；
   - 识别到 SD 卡容量正常且可用；
   - `su -c id` 正常工作。

## 2. 安装策略要点

- **目标存储**：选择 **SD 卡（`mu300sd`）**，不动内置 eMMC 的 `userdata` 与 GPT 分区表。
- **目标系统与内核**：选择带 MU300 控制面板的 `openwrt-luci` + 厂商 `5.4` 内核（稳定性与驱动兼容性经过最长时间验证）。
- **A/B 引导链一致性**：确保 `_a` 与 `_b` 槽位的 `uboot`、`sml`、`teecfg`、`trustos`、`vbmeta` 保持一致（`mu300-linux` 安装器或 `mu300-linux bootchain sync` 会先备份再同步）。
- **防失联回退保护**：保留默认失败回退（例如连续 5 次启动失败自动回到 Android `_a`）。
- **安全加固**：Linux USB ADB 建议仅授权机主本机公钥（`~/.android/adbkey.pub`），防止陌生电脑插线即获 root shell。
- **独立管理密码**：安装后记录 OpenWrt `root` 随机强密码到本地私密文件，不要写进公开文档。

## 3. 厂商 5.4 内核必做修复：`fw4` flowtable

在部分 `5.4` 内核版本下，首次启动执行 `fw4 check` 或重载防火墙可能出现：

```text
flowtable ft: Resource busy
```

**修复方法**：

1. 先备份原防火墙配置：
   ```sh
   cp /etc/config/firewall /etc/config/firewall.bak
   ```
2. 关闭软件流量加速（`flow_offloading`）：
   ```sh
   uci set firewall.@defaults[0].flow_offloading='0'
   uci commit firewall
   /etc/init.d/firewall restart
   fw4 check
   ```
3. 确认输出 `Ruleset passes nftables check.`。

## 4. 验收清单

1. **挂载检查**：`df -h` 确认 `/` 挂载于 SD 卡 `/dev/mmcblk1p1`（`ext4`）。
2. **蜂窝与卡槽**：确认 `sipa_eth0`（或本机对应逻辑卡槽）正常获取运营商 IP，RX/TX 数据包持续增长（不要盲目套用其他设备的 SIM1 补丁，先核对本机实际卡槽）。
3. **后台与认证**：手机/电脑连上热点或 USB（`192.168.77.1`），验证 LuCI `http://192.168.77.1/cgi-bin/luci/admin/home` 可正常登录，SSH 22 端口正常。
4. **绑定网卡真实 HTTPS 验收**：在 Windows 上测试时，若同时开了本机代理，务必对目标测试加上 `--noproxy '*'` 并绑定 USB 网卡地址，确认访问国内站点返回 HTTP 200。
5. **重启与双系统往返验收**：
   - OpenWrt 普通重启一次，确认蜂窝、`fw4`、Wi-Fi 均自动恢复；
   - 测试切回 Android（确认 Android 5G 联网正常）→ 再切回 OpenWrt（执行 `mu300-next-boot linux` 确认默认启动项）。
