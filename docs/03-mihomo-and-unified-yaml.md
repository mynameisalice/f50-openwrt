# 03. 独立 Mihomo 部署与多机统一 Secret Gist YAML

本章说明在 **F50（OpenWrt + 厂商 5.4 内核）** 上为何推荐独立官方 `Mihomo` + 本地 `MetaCubeXD`，以及如何做到 **ZTE F50 与 Cudy TR3000 只维护一份 GitHub Secret Gist YAML**。

## 1. 选型：为什么 5.4 内核不建议硬装 Nikki？

虽然 F50（8 核 T760 + ~1.4GB 可用内存 + 64GB SD 卡）硬件性能远高于 Cudy TR3000，但在当前**厂商 5.4 内核**下：

- **内核门槛**：`OpenWrt-nikki` 官方要求 **OpenWrt ≥ 24.10 且 Linux 内核 ≥ 5.13**。厂商 5.4 的 netfilter 栈缺少部分新版 nftables 特性（如之前实测 Mihomo `auto-redirect: true` 与 `fw4 flowtable` 均会报错）。
- **包签名 / vermagic 冲突**：`mu300-linux` 使用自编译内核，与 OpenWrt 官方源的 `kmod-nft-tproxy` / `kmod-nft-socket` / `kmod-tun` / `kmod-dummy` / `kmod-inet-diag` 存在签名不匹配，强装不仅麻烦，升级也易翻车。
- **本质相同**：Nikki 底层核心就是 **Mihomo**。独立运行官方 ARM64 `Mihomo` + 本地 `MetaCubeXD` + `procd` 自启脚本，既最轻量稳健，又能与 TR3000 共享同一套 MetaCubeXD 操作体验与 YAML 规则。

> 若确实想体验 Nikki，建议先将 F50 切换至 `mu300-linux` 的主线 **6.18 LTS 内核**，再解决 `apk` 包管理器的内核模块依赖。

## 2. F50 独立 Mihomo 部署要点（5.4 内核）

1. 从 [MetaCubeX/mihomo](https://github.com/MetaCubeX/mihomo/releases) 下载 `linux-arm64` 稳定版，核对 SHA-256 后放入 `/usr/local/bin/mihomo`（`0755`）。
2. 从 [Zephyruso/metacubexd](https://github.com/Zephyruso/metacubexd/releases) 下载静态面板解压至 `/etc/mihomo/ui/`（离线可用，不依赖外网面板）。
3. **预置 `Country.mmdb`**：如果使用的第三方规则列表（如 Wi-Fi Calling `classical` 规则）里包含 `GEOIP` 条目，Mihomo 在首次启动时若缺少 `/etc/mihomo/Country.mmdb` 会阻塞下载并导致超时/502。提前将校验过的 `Country.mmdb` 放到 `/etc/mihomo/Country.mmdb` 可彻底避免。
4. **5.4 内核稳定 TUN 参数**：
   - `stack: gvisor`
   - `auto-route: true`
   - `auto-redirect: false`（5.4 开启会报 `netlink receive: operation not supported`）
   - `auto-detect-interface: false` + 顶层 `interface-name: sipa_eth0`（按本机实际蜂窝接口填写）
   - `mtu: 1400`、`strict-route: true`
   - `route-exclude-address: [192.168.77.0/24]`
5. **防火墙与 DNS 接管**：
   - 创建仅覆盖 `mihomo` 网卡的防火墙区域 `f50_mihomo`，仅配置 `lan → f50_mihomo` 转发，控制器 `192.168.77.1:9090` 仅监听 LAN，绝不对 WAN 放行。
   - 参考 [f50-mihomo.init](../examples/scripts/f50-mihomo.init)：启动时将 `dnsmasq` 转发至 `127.0.0.1#1053` 并开启 `filter_aaaa='1'`，停止时自动还原原始 `dnsmasq` 设置。

## 3. 多机统一架构：一份 Secret Gist 同步 F50 + Cudy TR3000

两台设备底层都是 Mihomo，日常会改的 95% 内容（节点、订阅、策略组、规则集、`sniffer`、上游 DoH）完全一致，唯一不同的只有顶部少数环境字段：

| 差异字段 | ZTE F50（独立 Mihomo，5.4） | Cudy TR3000（Nikki / OpenClash） |
|---|---|---|
| `interface-name` | `sipa_eth0`（防 5G 出口环路） | 不写死，由路由器自动识别 WAN |
| `tun` 段 | `gvisor`、`auto-redirect: false`、`mtu: 1400` | 由 Nikki / OpenClash 接管或覆写 |
| `dns.listen` | `127.0.0.1:1053` | 插件按需自动覆写 |
| `external-controller` / `secret` | `192.168.77.1:9090` + 本机随机密钥 | 由插件自行管理 |

### 推荐落地流程

1. 基于模板 [shared-mihomo-config.example.yaml](../examples/shared-mihomo-config.example.yaml) 填入你的节点与订阅，**去掉设备专属的 `interface-name`、`secret` 和特定 LAN IP**。
2. 上传至 GitHub **Secret Gist（私密 Gist，切勿选 Public！）**。
3. **规则顺序提醒**：如果保留了「🏠 回家中转」等内网段代理规则（如 `192.168.10.0/24`、`10.126.126.0/24`），**必须写在 `RULE-SET,private_ip,DIRECT,no-resolve` 之前**，否则会被私网直连规则提前拦截。
4. **F50 端自动合并覆写**：
   - 将 [f50-override.example.yaml](../examples/f50-override.example.yaml) 填好本机随机密钥与实际接口名，保存至 `/etc/mihomo/f50-override.yaml`（`chmod 600`）。
   - 部署 [f50-mihomo-update-gist.sh](../examples/scripts/f50-mihomo-update-gist.sh) 至 `/usr/local/bin/f50-mihomo-update-gist`（`chmod 755`）。
   - 首次带参数执行并记忆 URL：
     ```sh
     /usr/local/bin/f50-mihomo-update-gist "https://gist.githubusercontent.com/<USER>/<GIST_ID>/raw/shared-mihomo-config.yaml"
     ```
   - 脚本会自动剔除通用 YAML 顶部设备差异键、将 `dns.listen` 重写为 `127.0.0.1:1053`、合并 `/etc/mihomo/f50-override.yaml`、执行 `mihomo -t` 校验、备份旧配置到 `config.yaml.prev`，通过后再重启服务。以后只需直接运行 `f50-mihomo-update-gist` 即可一键更新。
5. **Cudy TR3000 端**：
   - **Nikki**：填入同一份 Secret Gist Raw 地址，开启 **Mixin 混入**（自动覆写端口、控制面板和透明代理模式）。
   - **OpenClash**：订阅同一份 Secret Gist Raw 地址，开启基础覆写即可。
