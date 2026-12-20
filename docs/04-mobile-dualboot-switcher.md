# 04. 零电脑手机端双系统一键互切（iPhone & Android）

F50 没有屏幕，日常带出门维护时，最理想的状态是**连上 F50 Wi-Fi 即可用手机直接完成 OpenWrt ↔ Android 互切**，无需插电脑或敲 ADB。

## 1. OpenWrt → Android（开箱即用）

1. **手机浏览器一键点击（iOS / Android 通用）**：
   - 连接 F50 Wi-Fi，打开 `http://192.168.77.1/cgi-bin/luci/admin/home`（可添加到手机主屏幕）。
   - 首页点击 **「Switch to Android」** 并确认，系统会自动切好启动槽并重启进 Android。
2. **iPhone 快捷指令 / 手机 SSH**：
   - iPhone「快捷指令」→「通过 SSH 运行脚本」，主机 `192.168.77.1`，用户 `root`，脚本：
     ```sh
     mu300-next-boot android && reboot
     ```
3. **物理应急（连不上 Wi-Fi 时）**：
   - 卡针快速连按机身 Reset 孔 **5 次**，会自动重启回 Android。
   - *注意*：**不要长按 10 秒**，长按 10 秒会重置 OpenWrt 配置与密码（若误触，SSH 执行 `mu300-reset undo` 可恢复）。

## 2. Android → OpenWrt（零第三方二进制局域网网页方案）

原厂 Android 后台没有切系统按钮。利用 Android 侧已有的 **Magisk** 与自带 **BusyBox `httpd`**，可部署一个极轻量、仅监听内网、带随机口令校验的微型切换网页。完整模板见 [examples/android-web-switch/](../examples/android-web-switch/)。

### 安全性设计

- **严格内网绑定**：`httpd -p 192.168.0.1:8088`（只绑定 `br0` 内网地址，不监听 `0.0.0.0` 或 5G 公网 `sipa_eth0`）。
- **IP 白名单**：`httpd.conf` 仅允许 `192.168.0.0/24` 与 `127.0.0.1`，末尾 `D:*` 拒绝其他来源。
- **最小权限动作**：CGI 脚本仅接受 `POST` 请求，且 `action` 严格限定为白名单 `dryrun`（只读校验）或 `switch`（调用官方 `mu300_linux_switch/switch.sh --no-reboot` 修改 `misc` 32 字节并读回校验）。
- **口令保护**：设备端 `/data/adb/mu300-web-switch/token.sha256`（`chmod 600`）仅保存 16 位随机口令的 SHA-256 哈希；错误口令返回 `403`、延时 1 秒防爆破并写入日志。
- **防 CGI 挂起**：触发重启前先返回 HTTP 200 JSON，再通过 `$BB setsid ... >/dev/null 2>&1 </dev/null &` 延迟 2 秒重启，确保手机端收到完整响应而不是连接重置。

### 部署要点

详细部署、随机口令生成、自启验证与卸载命令见 [examples/android-web-switch/README.md](../examples/android-web-switch/README.md)。

> 如果以前 `/data/adb/modules/mu300_linux_switch/` 下存在 `disable` 文件，记得一并删除，这样 Android 重启后官方 `mu300-linux` 命令与 Magisk 界面 Action 按钮也会同步恢复可用。

## 3. 手机端使用方式

### iPhone 快捷指令（桌面一键切换）

1. 打开「快捷指令」App → 新建快捷指令。
2. 添加操作：**「获取 URL 内容」**。
3. URL：`http://192.168.0.1:8088/cgi-bin/switch`
4. 展开「显示更多」：
   - 方法：`POST`
   - 请求体：`表单（Form）`
   - 添加字段：`token` = `<你的切换口令>`，`action` = `switch`（测试校验填 `dryrun`）
5. 点底部共享按钮 →「添加到主屏幕」。

### Android / iPhone 浏览器

1. 手机连上 F50 Android 的 Wi-Fi，访问 `http://192.168.0.1:8088/`。
2. 输入切换口令（可勾选「在此手机浏览器记住口令」，并添加到桌面）。
3. 可先点「仅测试校验（Dry-Run，不重启）」验证，日常点「切换到 OpenWrt 并重启」。

## 4. 切换后的默认启动项提醒

从 Android 执行 `mu300-linux`（或点击本网页按钮）默认为**单次启动** OpenWrt。进入 OpenWrt 后若希望以后重启/断电也默认进 OpenWrt，记得确认：

```sh
mu300-next-boot status
mu300-next-boot linux   # 如需设为默认启动
```
