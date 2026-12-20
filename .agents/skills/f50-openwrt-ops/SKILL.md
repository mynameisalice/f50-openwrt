---
name: f50-openwrt-ops
description: >-
  Guides safe installation, backup, downgrade, dual-boot configuration, independent
  Mihomo proxy setup with unified multi-router Secret Gist YAML overrides, and
  mobile LAN web-switcher deployment for the ZTE F50 / MU300 (ums9620_2h10_feimao)
  running mu300-linux OpenWrt on an SD card. Activate when the user works on a ZTE F50
  / MU300, B16/B09 firmware backup or downgrade, OpenWrt 5.4 fw4/Mihomo configuration,
  TR3000+F50 unified Clash/Mihomo YAML, or phone-based Android/OpenWrt switching.
---

# ZTE F50 / MU300 OpenWrt Ops Skill

This skill encodes verified, safety-first procedures for setting up and maintaining OpenWrt (`mu300-linux`, vendor kernel `5.4`, SD card storage) on a ZTE F50 / MU300 alongside stock Android B09.

## Non-Negotiable Safety Rules

Read [references/safety-checklist.md](./references/safety-checklist.md) before touching any device partition or service. Key invariants:

1. **Read-only preflight first**: Inspect model, eMMC size, active slot, SD card, and existing configs before planning writes.
2. **Never flash foreign device-specific partitions**: Strictly exclude `miscdata`, `ztepersist`, `prodnv`, `metadata`, `splloader`, `gpt`, and `sgpt` from any downgrade archive.
3. **Verify every write**: Read back written partitions / staged binaries and compare SHA-256 against the source before moving to the next step.
4. **Ask before device writes**: Obtain explicit user confirmation before flashing partitions, modifying firewall/DNS, or installing autostart services.
5. **Zero secret leakage**: Never echo device serials, IMEI, ICCID, IMSI, MAC addresses, Wi-Fi passwords, OpenWrt passwords, Mihomo secrets, switch tokens, node UUIDs, or subscription URLs in chat or public repos.

## Core Workflows

See [references/workflows.md](./references/workflows.md) for exact command sequences and acceptance criteria for each phase:

1. **B16 Backup → Selective B09 Downgrade → Magisk Root**: Split `super` into shorter `spd_dump` passes, validate primary + secondary GPT, preserve `misc+0x800` `BCAB`, fix Magisk stub `RC=13` with matching official APK, grant Superuser strictly to `com.android.shell`.
2. **SD Card OpenWrt (`mu300-linux` `openwrt-luci` + vendor `5.4`)**: Install to `mu300sd` (`ext4`) without touching eMMC `userdata`/GPT, disable `flow_offloading` (`fw4` `Resource busy` fix), verify cellular mapping (`sipa_eth0` vs SIM1), bound-USB HTTPS, reboot persistence, and A/B round-trip.
3. **Independent Official Mihomo + Unified Multi-Router Secret Gist YAML**: Prefer standalone `Mihomo` + local `MetaCubeXD` over `OpenWrt-nikki` on vendor `5.4` kernel. Set `auto-redirect: false`, `stack: gvisor`, `mtu: 1400`, pre-stage `Country.mmdb`, keep device-agnostic YAML in a GitHub Secret Gist (for both F50 and Cudy TR3000), and auto-merge `/etc/mihomo/f50-override.yaml` via `f50-mihomo-update-gist`.
4. **Zero-PC Mobile Dual-Boot Switcher (iPhone & Android)**: OpenWrt → Android via LuCI `Switch to Android` / Shortcuts SSH / 5× Reset pin. Android → OpenWrt via Magisk BusyBox `httpd` bound strictly to `192.168.0.1:8088`, IP allowlist, SHA-256 token auth, POST-only CGI delegating to official `switch.sh --no-reboot` + detached `setsid` reboot.

## Troubleshooting

When encountering USB enumeration errors, `RC=13`, `fw4 Resource busy`, Mihomo `auto-redirect` errors, `502`/`SSL EOF`, Windows `curl.exe` proxy collisions, Android shebang errors, or BusyBox `httpd` CGI hangs, consult [references/pitfalls.md](./references/pitfalls.md).
