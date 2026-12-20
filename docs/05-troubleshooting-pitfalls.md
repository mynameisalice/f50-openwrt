# 05. 实战避坑清单（12 个已验证问题与解决方法）

| # | 阶段 | 现象 / 报错 | 根因 | 已验证解决方法 |
|---|---|---|---|---|
| 1 | 连接 | USB 枚举失败 `Set Address Failed`（`VID_0000&PID_0004`） | USB-A 转接线材或供电/信号质量不足 | 更换支持数据的 **Type-C 直连数据线** |
| 2 | 备份 | B16 开启 `#usb_port` 后无 ADB 设备 | 部分原厂 `B16` 固件限制了 `#usb_port` 调试模式 | 先 `spd_dump --kickto 2` 完整备份 B16，再安全降级到 `B09` |
| 3 | 备份 | `spd_dump r all` 读取 `super` 到约 77% 中途断开 | 单次超长 USB 传输（>5 分钟）触发链路中断 | 将分区拆成多批短任务（单批 <2.5 分钟），补读 `sgpt.bin` 并校验主备 GPT CRC |
| 4 | 降级 | 降级包里出现 `miscdata.bin`、`ztepersist.bin`、`metadata.bin` | 打包者误将个人机器专属分区打进压缩包 | **严禁刷入**任何设备专属 NV/IMEI/校准/GPT/SPL 分区；合并 `misc` 时保留原机 `misc+0x800` `BCAB` 块 |
| 5 | Root | `su -c id` 报 `Permission denied (RC=13)` | Magisk boot 镜像启动的是 Stub APK，尚未完成环境修复与授权 | 安装同版本官方 Magisk APK → 完成官方环境修复 → 仅授权 `com.android.shell` |
| 6 | OpenWrt | 厂商 `5.4` 内核 `fw4 check` 报 `flowtable ft: Resource busy` | `5.4` 内核与默认开启的软件 `flow_offloading` 兼容问题 | 备份 `/etc/config/firewall` 后设置 `flow_offloading='0'` 并重载防火墙，验证 `fw4 check` |
| 7 | Mihomo | `auto-redirect: true` 报错 `netlink receive: operation not supported` | 厂商 `5.4` 内核 netfilter 不支持 Mihomo `auto-redirect` | 改用 `auto-redirect: false`、`stack: gvisor`、`auto-route: true`、`mtu: 1400`、`interface-name: sipa_eth0` |
| 8 | Mihomo | 代理启动超时 / 502 Bad Gateway / SSL EOF | 第三方 `classical` 规则集含 `GEOIP` 条目，阻塞下载 `Country.mmdb` | 提前将校验过的官方 `Country.mmdb` 放到 `/etc/mihomo/Country.mmdb` |
| 9 | 验收 | Windows 上 `curl.exe` 访问 GitHub 或 F50 LAN 超时/重置 | F50 RNDIS 抢占默认路由，且 `curl.exe` 默认不读系统代理设置 | 拉取外网时显式传 `-x http://127.0.0.1:<代理端口>`；测 F50 LAN 与绑定网卡外网时必加 `--noproxy '*'` |
| 10 | 手机切换 | Android 上脚本报 `not found` 或 syntax error | Android shell 位于 `/system/bin/sh`（无 `/bin/sh`），或文件含 Windows CRLF 换行 | 所有脚本与 CGI 统一使用 `#!/system/bin/sh` 且严格 **LF (`\n`)** 换行 |
| 11 | 手机切换 | BusyBox `httpd` CGI 触发后台 `reboot` 后浏览器挂起/连接重置 | 后台子进程继承了 CGI 的 stdout/stderr 管道，导致 `httpd` 等不到 EOF | 先输出 HTTP 200 JSON，再使用 `$BB setsid ... >/dev/null 2>&1 </dev/null &` 脱离会话延迟重启 |
| 12 | 手机切换 | Android 上 `mu300-linux` 提示 `inaccessible or not found` | `/data/adb/modules/mu300_linux_switch/disable` 标志文件存在 | 删除该 `disable` 文件并重启 Android 一次，同时确保 `switch.sh` 通过绝对路径调用 |

## 额外提醒（Windows PowerShell 5.1）

- 不要使用 `&&` 或 `||` 拼接命令，PowerShell 5.1 不支持，改用 `;` 并检查 `$LASTEXITCODE`。
- 往 `adb shell` 传复杂命令时，避免在 PowerShell 双引号里写 `$VAR`（会被本地提前展开成空字符串），优先把脚本写成 LF 文件后 `adb push` 到 `/tmp/` 或 `/data/local/tmp/` 再执行。
