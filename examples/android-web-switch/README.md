# Android 端局域网一键切换 OpenWrt（Magisk BusyBox `httpd` 模板）

这是一个**零第三方二进制、严格仅监听内网 (`192.168.0.1:8088`)、SHA-256 口令鉴权**的微型网页切换器，支持 iPhone（Safari / 快捷指令）和 Android 手机一键把 F50 从 Android 切回 OpenWrt。

## 文件说明

| 文件 | 安装路径 | 权限 |
|---|---|---|
| `httpd.conf` | `/data/adb/mu300-web-switch/httpd.conf` | `0600` |
| `token.sha256`（自行生成） | `/data/adb/mu300-web-switch/token.sha256` | `0600` |
| `www/index.html` | `/data/adb/mu300-web-switch/www/index.html` | `0644` |
| `www/cgi-bin/status` | `/data/adb/mu300-web-switch/www/cgi-bin/status` | `0755` |
| `www/cgi-bin/switch` | `/data/adb/mu300-web-switch/www/cgi-bin/switch` | `0755` |
| `90-mu300-web-switch.sh` | `/data/adb/service.d/90-mu300-web-switch.sh` | `0755` |

## 生成随机口令与 `token.sha256`

在电脑上用 Python 生成（仅把哈希放上设备，明文口令保存在本地私密记录里）：

```sh
python3 -c 'import hashlib, secrets; a="ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"; t="".join(secrets.choice(a) for _ in range(16)); print("TOKEN:", t); open("token.sha256","w",newline="\n").write(hashlib.sha256(t.encode()).hexdigest()+"\n")'
```

## 部署步骤（Android 已 Root + Magisk）

1. 确保所有脚本文件均保持 **Unix LF (`\n`)** 换行（Windows 下勿用记事本改写为 CRLF）。
2. 通过 `adb push` 上传上述文件与生成的 `token.sha256` 到 `/data/local/tmp/mu300-ws-stage/`。
3. 在 root shell 中安装、设置权限并启动：
   - `chown -R 0:0 /data/adb/mu300-web-switch /data/adb/service.d/90-mu300-web-switch.sh`
   - `chmod 700 /data/adb/mu300-web-switch`
   - `chmod 600 /data/adb/mu300-web-switch/token.sha256 /data/adb/mu300-web-switch/httpd.conf`
   - `chmod 755 /data/adb/mu300-web-switch/www /data/adb/mu300-web-switch/www/cgi-bin`
   - `chmod 644 /data/adb/mu300-web-switch/www/index.html`
   - `chmod 755 /data/adb/mu300-web-switch/www/cgi-bin/status /data/adb/mu300-web-switch/www/cgi-bin/switch /data/adb/service.d/90-mu300-web-switch.sh`
   - 若存在 `/data/adb/modules/mu300_linux_switch/disable`，一并删除以恢复 `mu300-linux` CLI 与 Magisk Action 按钮。
   - 执行 `sh /data/adb/service.d/90-mu300-web-switch.sh` 启动服务。

## 验收检查

1. `ss -tlnp | grep 8088` 必须仅显示 `192.168.0.1:8088`（**不是** `0.0.0.0:8088` 或 `*:8088`）。
2. `GET http://192.168.0.1:8088/` → HTTP 200；`GET /cgi-bin/status` → HTTP 200。
3. `GET /cgi-bin/switch` → HTTP 405；错误口令 → HTTP 403；非法 `action` → HTTP 400。
4. 正确口令 + `action=dryrun` → HTTP 200（输出 `dry run: nothing was written`）。
5. 重启 Android 后确认服务自动拉起，再用 `action=switch` 实测返回 HTTP 200 并成功切入 OpenWrt。

## 卸载方法

在 Android root 下执行并重启：

```sh
rm -rf /data/adb/mu300-web-switch /data/adb/service.d/90-mu300-web-switch.sh
```
