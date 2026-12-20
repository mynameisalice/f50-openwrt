# Diagnostic & Pitfall Lookup Table

| Symptom / Error | Root Cause | Verified Fix |
|---|---|---|
| `Set Address Failed` / `VID_0000&PID_0004` | USB-A cable or poor data/power integrity | Switch to a data-capable Type-C cable |
| B16 `#usb_port` shows no ADB | Stock B16 restricts USB debug mode | Back up B16 via `spd_dump --kickto 2`, downgrade selectively to B09 |
| `spd_dump r all` drops mid-`super` | Single USB read >5 min disconnects | Split into shorter passes (<2.5 min), capture `sgpt.bin`, verify GPT CRCs |
| Downgrade zip contains `miscdata` / `ztepersist` / `metadata` | Foreign unit's unique partitions included | Exclude all unique NV/IMEI/calibration/GPT/SPL partitions; preserve `misc+0x800` `BCAB` |
| Magisk `su -c id` returns `Permission denied (RC=13)` | Stub APK booted without full environment setup | Install matching official Magisk APK, complete repair, grant only `com.android.shell` |
| `fw4 check`: `flowtable ft: Resource busy` | Vendor `5.4` kernel incompat with `flow_offloading` | Backup `/etc/config/firewall`, set `flow_offloading='0'`, restart firewall |
| Mihomo: `auto redirect: ... operation not supported` | Vendor `5.4` kernel lacks required netfilter hook | Set `auto-redirect: false`, `stack: gvisor`, `auto-route: true`, `mtu: 1400`, `interface-name` |
| Mihomo `502` / `SSL EOF` / startup timeout | Classical list contains `GEOIP`, blocking `Country.mmdb` download | Pre-stage verified official `/etc/mihomo/Country.mmdb` |
| Windows `curl.exe` times out to GitHub or LAN | F50 RNDIS takes default route; `curl.exe` ignores system proxy | Pass `-x http://127.0.0.1:<port>` for GitHub; pass `--noproxy '*'` for F50 LAN and bound tests |
| Android script fails `not found` / syntax error | Wrong shebang (`/bin/sh`) or CRLF endings | Use `#!/system/bin/sh` and strict LF (`\n`) |
| BusyBox `httpd` CGI hangs on reboot | Child process holds stdout/stderr pipe open | Print HTTP 200 JSON first, then spawn detached `$BB setsid ... >/dev/null 2>&1 </dev/null &` |
| `mu300-linux: inaccessible or not found` | Stale `/data/adb/modules/mu300_linux_switch/disable` | Delete the `disable` file and reboot Android |
| PowerShell 5.1 quoting bugs in `adb shell` | No `&&`/`||`; `$VAR` expanded locally in double quotes | Use `;` + `$LASTEXITCODE`; push LF scripts instead of long inline double-quoted commands |
