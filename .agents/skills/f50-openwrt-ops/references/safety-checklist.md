# Safety & Privacy Checklist (Mandatory)

Apply every check below when operating on a ZTE F50 / MU300:

## Device Write Safety
- [ ] Run read-only checks first (`getprop ro.build.display.id`, `ro.boot.slot_suffix`, partition table, `ip -4 addr`, `df -h`).
- [ ] On 32GB eMMC units (`userdata` fills disk), prefer SD card installation (`mu300sd`) so GPT and `userdata` stay untouched.
- [ ] Complete and verify a full stock backup (including `sgpt.bin` and primary/secondary GPT CRC check + `MANIFEST.sha256.json`) before any downgrade or root write.
- [ ] Audit every file inside community downgrade archives and **exclude**:
  - `miscdata`, `ztepersist`, `prodnv`, `metadata`, `splloader`, `gpt`, `sgpt`
- [ ] When `misc` must trigger Recovery `--wipe_data`, merge the BCB header onto the **original device `misc.bin`**, keeping `misc+0x800` `BCAB` intact.
- [ ] After flashing any partition or pushing any script/binary, read back and confirm matching SHA-256.
- [ ] Keep 5-attempt Android fallback enabled in `mu300-linux` boot config.
- [ ] Restrict Linux USB ADB to the owner's `adbkey.pub`.
- [ ] Get explicit user confirmation before flashing, modifying firewall/DNS, or enabling persistent services.

## Privacy & Redaction
- [ ] Store all backups, credentials, generated tokens, and live YAML files in a private directory outside any Git repository.
- [ ] Never print or commit: device serial, IMEI, ICCID, IMSI, MAC addresses, Wi-Fi PSK, OpenWrt root password, Mihomo API secret, switch token, node UUIDs/passwords, or subscription URLs.
- [ ] Remind the user to always upload Mihomo YAML files containing real nodes/subscriptions as a **GitHub Secret Gist**, never Public.
- [ ] Run an automated secret scan across any repository or skill folder before publishing.
