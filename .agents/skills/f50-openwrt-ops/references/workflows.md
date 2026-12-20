# Verified Workflows & Acceptance Criteria

## 1. B16 Backup → Selective B09 Downgrade → Magisk Root
1. Use a data-capable Type-C cable and signed Unisoc Windows drivers (`sprdadb`, `sprdvcom`, `sprdvmdm`, `rdavcom`).
2. Enter `spd_dump --kickto 2` and back up all stock partitions in short passes (<2.5 min each so `super` does not drop mid-transfer). Also capture `sgpt.bin`.
3. Verify primary and secondary GPT validity and write `MANIFEST.sha256.json`.
4. Audit B09 archive; exclude all device-specific partitions (`miscdata`, `ztepersist`, `prodnv`, `metadata`, `splloader`, `gpt`, `sgpt`).
5. Flash approved B09 partitions; read back and confirm SHA-256 match.
6. Flash `trustos_a` (patched) and `boot_a` (Magisk-patched); read back and verify SHA-256.
7. Boot B09 Android, enable `#usb_port`, install matching official Magisk APK (fixes stub `RC=13`), run official environment repair, grant Superuser **only** to `com.android.shell`.
8. **Gate**: Reboot Android and verify `adb shell /debug_ramdisk/su -c id` returns `uid=0(root)`.

## 2. SD Card OpenWrt (`mu300-linux`, `openwrt-luci`, Kernel `5.4`)
1. Verify downloaded `mu300-linux` release assets against `SHA256SUMS`.
2. Run read-only installer check (`--check` / `-Check`) confirming device, slot `_a`, root, and SD card capacity.
3. Install `openwrt-luci` + vendor kernel `5.4` onto SD card (`ext4`, label `mu300sd`), mirror A/B bootchain parity, retain 5-attempt Android fallback, restrict Linux ADB to owner's `adbkey.pub`.
4. Backup `/etc/config/firewall` to `/etc/config/firewall.bak`, set `firewall.@defaults[0].flow_offloading='0'`, restart firewall, verify `fw4 check` prints `Ruleset passes nftables check.`.
5. **Gate**:
   - `/` mounted on SD card `/dev/mmcblk1p1`.
   - Cellular interface (e.g., `sipa_eth0`) up with growing RX/TX (confirm logical slot before applying any SIM1 workaround).
   - Bound-USB HTTPS (with `--noproxy '*'`) returns HTTP 200.
   - OpenWrt reboot persistence and Android ↔ OpenWrt round-trip both pass.

## 3. Independent Official Mihomo + Unified Secret Gist YAML
1. Why standalone Mihomo on vendor `5.4`: `OpenWrt-nikki` requires OpenWrt >= 24.10, kernel >= 5.13, and matching upstream `kmod-nft-tproxy`/`kmod-nft-socket` packages.
2. Stage verified official `mihomo` ARM64 binary (`/usr/local/bin/mihomo`, `0755`), local `MetaCubeXD` (`/etc/mihomo/ui/`), and `/etc/mihomo/Country.mmdb` (prevents blocking on `GEOIP` rules in classical lists).
3. Use `5.4`-safe TUN settings in `/etc/mihomo/f50-override.yaml` (`0600`): `stack: gvisor`, `auto-route: true`, `auto-redirect: false`, `auto-detect-interface: false`, `interface-name: sipa_eth0`, `mtu: 1400`, `route-exclude-address: [192.168.77.0/24]`, `external-controller: 192.168.77.1:9090`, local random `secret`.
4. Firewall & DNS: dedicated `f50_mihomo` zone (`lan -> f50_mihomo`), `procd` init script sets `dnsmasq` to `127.0.0.1#1053` + `filter_aaaa='1'` on start and restores defaults on stop.
5. Unified Gist YAML (F50 + Cudy TR3000): remove `interface-name`, F50 IP, and `secret` from the shared YAML; place home-relay CIDR rules (e.g., `192.168.10.0/24`) **before** `RULE-SET,private_ip,DIRECT,no-resolve`. TR3000 uses Nikki Mixin / OpenClash overwrite; F50 uses `f50-mihomo-update-gist` to strip device-specific keys, enforce `dns.listen: 127.0.0.1:1053`, merge `f50-override.yaml`, run `mihomo -t`, backup `config.yaml.prev`, and restart.
6. **Gate**: No duplicate top-level YAML keys, `mihomo -t` passes, TUN `mihomo` + `ip rule` table `2022` live, UI `200`, domestic `200`, foreign `204`, and reboot persistence verified.

## 4. Zero-PC Mobile Dual-Boot Switcher
1. **OpenWrt → Android**: LuCI `Switch to Android` button (`192.168.77.1/cgi-bin/luci/admin/home`), iPhone Shortcuts SSH (`mu300-next-boot android && reboot`), or 5× quick Reset pin press (never hold 10s).
2. **Android → OpenWrt**: Deploy Magisk BusyBox `httpd` via `/data/adb/service.d/90-mu300-web-switch.sh`:
   - Bind strictly to `192.168.0.1:8088` (on `br0`, never `0.0.0.0` or `sipa_eth0`).
   - Use `httpd.conf` (`A:192.168.0.0/24`, `A:127.0.0.1`, `D:*`).
   - Store only SHA-256 hash of a 16-char random token in `/data/adb/mu300-web-switch/token.sha256` (`0600`).
   - All scripts use `#!/system/bin/sh` and strict Unix LF (`\n`) endings.
   - CGI `switch`: POST-only, `CONTENT_LENGTH <= 256`, allowlist `dryrun|switch`, `sleep 1` + log on auth failure, call `mu300_linux_switch/switch.sh --no-reboot`, return HTTP 200 JSON **before** spawning detached reboot (`$BB setsid /system/bin/sh -c 'sleep 2; /system/bin/svc power reboot || /system/bin/reboot' >/dev/null 2>&1 </dev/null &`).
   - Remove stale `/data/adb/modules/mu300_linux_switch/disable` if present.
3. **Gate**: `ss -tlnp` shows only `192.168.0.1:8088`; verify HTTP `200` (`/` & `status`), `405` (GET `switch`), `403` (bad token), `400` (bad action), `200` (`dryrun`), Android reboot autostart, and real `switch` → OpenWrt up.
