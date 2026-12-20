# 中兴 F50 / MU300 OpenWrt（SD 卡方案）实战手册 & Agent Skill

这是一套面向 **ZTE F50 / MU300（`ums9620_2h10_feimao`，32GB eMMC + 64GB SD 卡）** 的完整开源实战手册与可复用 AI Agent Skill。全仓库所有文档、配置与脚本模板均已**彻底脱敏**，不包含任何个人序列号、IMEI、MAC、密码、节点或订阅地址。

覆盖完整闭环：**原厂 B16 完整备份校验 → 安全降级 B09 + Magisk Root → SD 卡安装 OpenWrt 5.4（保留 Android 双系统） → 独立 Mihomo + MetaCubeXD 与多机统一 Secret Gist YAML（F50 + Cudy TR3000） → iPhone / Android 手机零电脑一键双系统互切**。

## 整体架构

```mermaid
flowchart TD
    A["原厂 B16 锁 Bootloader (eMMC)"] -->|"spd_dump --kickto 2 分段完整备份 + GPT 校验"| B["安全降级 B09 (剔除异机 NV/IMEI) + Magisk Root"]
    B -->|"mu300-linux v2026+ (slot _b)"| C["SD 卡 ext4 (mu300sd): OpenWrt 25.12 + 厂商 5.4 内核"]
    B -->|"slot _a 保留原厂 Android"| D["Android B09 (192.168.0.1)"]
    D -->|"Magisk BusyBox httpd (192.168.0.1:8088, Token SHA-256)"| C
    C -->|"LuCI Switch to Android / Reset 孔连按 5 次"| D
    E["GitHub Secret Gist (设备无关通用 YAML)"] -->|"Mixin / 覆写"| F["Cudy TR3000 (Nikki / OpenClash)"]
    E -->|"f50-mihomo-update-gist + f50-override.yaml"| G["ZTE F50 独立 Mihomo (gvisor TUN + MetaCubeXD)"]
```

## 文档目录

| 文档 | 内容说明 |
|---|---|
| [01-backup-downgrade-root.md](./docs/01-backup-downgrade-root.md) | 硬件识别、B16 完整分段备份、剔除异机 NV 安全降级 B09、Magisk 环境修复与 Root 校验 |
| [02-openwrt-sd-setup.md](./docs/02-openwrt-sd-setup.md) | SD 卡安装 `openwrt-luci`（5.4 内核）、A/B 引导链同步、`fw4 flow_offloading` 修复与蜂窝验收 |
| [03-mihomo-and-unified-yaml.md](./docs/03-mihomo-and-unified-yaml.md) | 为何 5.4 内核选独立 Mihomo 而非 Nikki、5.4 TUN 坑位、以及 F50 + Cudy TR3000 统一 Secret Gist YAML 自动覆写方案 |
| [04-mobile-dualboot-switcher.md](./docs/04-mobile-dualboot-switcher.md) | 零电脑手机端双向切换：OpenWrt LuCI / iPhone 快捷指令，以及 Android 端局域网带口令网页切换器 |
| [05-troubleshooting-pitfalls.md](./docs/05-troubleshooting-pitfalls.md) | 项目实测踩过的 12 个典型坑位、报错原文与已验证解决方法 |

## 脱敏模板与脚本

- [shared-mihomo-config.example.yaml](./examples/shared-mihomo-config.example.yaml)：双机通用的设备无关 Mihomo YAML 模板（含 `🏠 回家中转`、5 个精简业务组与 MRS 规则集）
- [f50-override.example.yaml](./examples/f50-override.example.yaml)：F50 本机专属覆写模板（`sipa_eth0`、`gvisor` TUN、本地 `secret`）
- [f50-mihomo-update-gist.sh](./examples/scripts/f50-mihomo-update-gist.sh)：F50 一键拉取 Gist 并自动合并本地覆写、校验重启脚本
- [f50-mihomo.init](./examples/scripts/f50-mihomo.init)：OpenWrt `procd` 自启服务脚本模板（启停自动接管/恢复 `dnsmasq`）
- [android-web-switch/](./examples/android-web-switch/)：Android 端 Magisk BusyBox `httpd` 局域网一键切换 OpenWrt 完整模板

## AI Agent Skill 复用

仓库内置标准 Skill：[`.agents/skills/f50-openwrt-ops/SKILL.md`](./.agents/skills/f50-openwrt-ops/SKILL.md)。

- **项目级使用**：将本仓库设为工作区，支持 `.agents/skills/` 的 Agent（如 Antigravity）会自动按需加载该 Skill。
- **全局使用**：将 `.agents/skills/f50-openwrt-ops/` 复制到 `~/.gemini/config/skills/f50-openwrt-ops/`（其他支持 `SKILL.md` 的 Agent 也可按对应目录放置）。

该 Skill 会强制执行：**先只读检查 → 严禁刷入异机 NV/IMEI → 每次写入读回 SHA-256 → 写设备前确认 → 全程隐私脱敏**。

## 风险与免责声明

- 刷机、降级、修改 `boot` / `trustos` / `misc` 分区存在变砖与数据丢失风险，**务必先完成完整备份并校验主备 GPT 与 SHA-256**，切勿在无法承受损坏风险的设备上盲目操作。
- 严禁将他人备份中的 `miscdata`、`ztepersist`、`prodnv`、`metadata`、`splloader` 等设备专属分区刷入本机。
- 本仓库仅分享技术流程与脱敏配置模板，不提供固件、Root 包、节点、订阅链接或任何绕过监管的工具。

## 致谢与参考

- [dikeckaan/mu300-linux](https://github.com/dikeckaan/mu300-linux) — MU300 / F50 主线与厂商内核 Linux / OpenWrt 移植项目
- [atongrun/f50-256g-openwrt-guide](https://github.com/atongrun/f50-256g-openwrt-guide) — F50 OpenWrt 严谨操作规范与避坑记录
- [MetaCubeX/mihomo](https://github.com/MetaCubeX/mihomo) — Mihomo (Clash Meta) 内核
- [Zephyruso/metacubexd](https://github.com/Zephyruso/metacubexd) — MetaCubeXD 管理面板
