# 01. 原厂 B16 备份、安全降级 B09 与 Magisk Root

本章记录在 **32GB eMMC 版本 ZTE F50 / MU300** 上，从纯原厂锁 Bootloader `B16` 安全备份、剔除异机分区降级 `B09` 并完成 Magisk Root 的关键步骤与安全红线。

> **核心原则**：在没有完成完整原厂备份并校验通过前，绝不做任何写入操作。

## 1. 硬件识别与方案选择

- **板型 / 芯片**：`ums9620_2h10_feimao`（Unisoc T760 / UMS9620）
- **32GB eMMC 版本特点**：eMMC 末尾没有未分配空间，`userdata` 几乎占满整盘。若强行装入内置存储，需要重写 GPT 并清空 Android 数据；**插入一张 SD 卡（如 64GB）把 OpenWrt 放在 SD 卡上，可完全不动 GPT 和 `userdata`**。
- **连接线要求**：优先使用支持数据的 **USB-C to USB-C（Type-C）数据线**。部分 USB-A 转接或劣质线会出现枚举失败（`Set Address Failed` / `VID_0000&PID_0004`）。
- **Windows 驱动**：提前安装带签名的展锐（Unisoc）Win10/11 驱动（`sprdadb`、`sprdvcom`、`sprdvmdm`、`rdavcom`）。

## 2. 为什么需要从 B16 降级到 B09

- 在部分原厂 `B16` 固件中，打开后台 `#usb_port` 后 USB 端口仍停留在原厂普通模式（不暴露 ADB 接口）。
- 降级到 `B09` 后，`#usb_port` 可稳定暴露调试端口与持久 ADB，配合 `trustos_a` 补丁与 Magisk `boot_a` 即可在锁 Bootloader 下启动自定义 `boot_b`（OpenWrt）。

## 3. 原厂 B16 完整备份（`spd_dump --kickto 2`）

1. 通过展锐下载工具进入 `spd_dump --kickto 2` 模式（切勿随意执行擦除或全盘写操作）。
2. **分段读取避开长连接断流**：整盘 `super` 分区较大，单次 `r all` 持续超过 5 分钟可能中途 USB 断开。建议按分区拆成多批读取（每批控制在 2.5 分钟以内）。
3. **补读备分区表 `sgpt.bin`**：除主 GPT 外，单独读取备份 GPT（`sgpt.bin`），并用校验脚本验证主备 GPT CRC 均有效（`valid_gpt: True`）。
4. **生成哈希清单**：对全部备份文件生成 `MANIFEST.sha256.json`，存放在**非 Git 私密目录**（备份包含本机 IMEI 与校准数据，绝不可公开上传）。

## 4. 降级包审计与安全刷写（最关键红线）

很多社区流传的 B09 降级包里会混入**打包者那台机器的专属分区**。刷写前必须逐个核对文件清单：

| 绝对禁止刷入的分区 | 原因 |
|---|---|
| `miscdata` | 设备专属标识/标志位 |
| `ztepersist` | 持久化设备专属数据 |
| `prodnv` | IMEI 与射频校准核心数据（丢失无法靠通用包恢复） |
| `metadata` | 本机加密元数据 |
| `splloader` / `gpt` / `sgpt` | 破坏本机引导或分区表风险极高 |

**正确做法**：

1. 仅刷入 `B09` 对应的通用系统/基带/引导分区（如 `super`、`boot_a` 等，跳过上表所有设备专属分区）。
2. **保留原厂 `misc` 的槽位控制块**：如降级需要触发 Recovery `--wipe_data`，应将 BCB 指令合并到**本机原厂 `misc.bin`** 的前面区域，**完整保留 `misc+0x800` 偏移处的 `BCAB` 槽位控制块**。
3. **写入即读回校验**：每一批写完后立即读回对应分区，核对写入范围的 SHA-256 与源文件 100% 一致，再进入下一步。

## 5. TrustOS 补丁与 Magisk Root 校验

1. 按经过核验的 B09 Root 方案刷入 `trustos_a`（补丁版）与 `boot_a`（Magisk 修补版），立即读回校验 SHA-256。
2. 开机进入 B09 Android，打开 `#usb_port` 确认 ADB 可用。
3. **避免 Stub 权限拒绝（`RC=13`）**：刷入的 Magisk boot 镜像若对应 stub APK，执行 `su -c id` 会报 `Permission denied (RC=13)`。需安装与 boot 镜像**版本匹配的官方 Magisk APK**，打开应用完成官方「修复运行环境」。
4. 在 Magisk「超级用户」页面，**仅向 `com.android.shell` 授权 Root**（保持最小授权原则）。
5. **验收标准**：重启 Android 一次后，执行：
   ```sh
   adb shell /debug_ramdisk/su -c id
   ```
   必须返回 `uid=0(root)` 且重启后依然生效。
