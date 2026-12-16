# Lecoo N155A 的电池、合盖 S4 与唤醒后闪烁实验

生成日期　2026-12-16

概要　这是一台 Ryzen 7 H 255、Radeon 780M（1002:1900）、32 GB 的 N155A 实机记录，附可独立核对的源码和 OpenCore 片段。默认 EFI 未改动。

> **审查提醒**　按贡献者提供的说明，本次实机适配代码全程由 `gpt-6.3-astra` 编写，请注意审查甄别。该说明仅指新增适配部分，第三方驱动与补丁归原作者。下列实机验收项均通过。检查脚本已离线验证。公开版改用了通用路径并将电源设置改为手动步骤，未按这份部署示例重新进行整机测试，也未在第二台机器上验证。

## 测试边界

| 项目 | 实测结果 |
| --- | --- |
| 基线 | Tahoe 26.7.4（25G429），OpenCore 1.0.8，nullarc 0.4.0-alpha 用户态，Build 34 派生内核组件 |
| 电池 | 交流充电 → 拔电放电 → 接回充电。电流约 +2080、−2320、+2088 mA。接回后显示从 68% 升到 71% |
| S4 | 外接引导手动休眠和合盖休眠各一次，内置引导合盖再一次。每次恢复后启动会话、Finder 和 WindowServer 进程号均保留，日志显示 `Wake from Hibernate`，显卡约 4 秒恢复 |
| 显示 | 最终内置引导恢复后 1440×900 2×、120 Hz。Metal 计算读回 4096/4096，拖动窗口时菜单栏和 Dock 不再闪烁，Finder 拖动 DMG 内应用图标未见残影 |
| 回归 | 触控板仍为 GPIO 8，键盘和多指手势已试用。有线、无线接口在恢复后均为 active |

**不能直接混装本仓库的定制 Build 48 和这套 Build 34 组件。** 未在仓库原始 26.6.2 环境上做兼容性验证。没有测试电池供电下 S4、整夜掉电、低电量、外接屏或长时间视频捕获。按电源键恢复，未验证仅开盖自动唤醒。不要依赖合盖就立即装包。

## 先核对固件

先保存完整 EFI、当前启动盘、原 `PhxAccel.kext`、对应辅助内核集合和 `pmset -g custom`。用可独立启动的外接盘测试，保留未打补丁的恢复配置。不要公开原机 ACPI 转储、系统标识或整份配置。

在本目录执行。检查器只读原始 DSDT，校验表头、校验和、参考 SHA-256、表 ID、长度和每个补丁的唯一匹配。固件不同就停止，重新核对 EC 字段和方法。

```sh
python3 check_dsdt.py /path/to/original/DSDT.aml
python3 check_dsdt.py /path/to/original/DSDT.aml --sleep
```

参考 DSDT 为 53410 字节。两个 `*.fragment.plist` 只列改动项，按键合并，保留现有数组和启动项。**不能把片段当作完整 config.plist。** 每次改动均用匹配版本的 `ocvalidate` 检查完整配置，再核对文件和加载顺序。ACPI 校验无法证明可唤醒。

## 仅适配电池

1. 核对 `_SB.PCI0.SBRG.H_EC`、`BAT0`、`ADP1` 和 EC 字段。编译 `iasl SSDT-NBAT.dsl`，将 AML 放入测试盘 `EFI/OC/ACPI`。
2. 同时合并 `battery.fragment.plist` 中的 Add 和三条 Patch。使用 [ECEnabler 1.0.6](https://github.com/1Revenger1/ECEnabler/releases/tag/1.0.6) 与 [SMCBatteryManager 1.3.8](https://github.com/acidanthera/VirtualSMC/releases/tag/1.3.8)，顺序为 VirtualSMC、ECEnabler、SMCBatteryManager。已有条目只需核对和启用，不要重复注入。
3. 用 `pmset -g batt` 与 `ioreg -rc AppleSmartBattery -lw0 -d1` 对照，拔插电源后分别等至少一轮更新，实测约一分钟。核对电流方向、充电标志和容量变化。

原 _BIF 用 mWh 且设计电压未知。实测 80080 截成低 16 位后只有 14544。补丁用 EC 的 B1DC 和 BPCN 换算 mAh，_BST 返回对应电流和电压。_PSR 直接读 ECWR 位 0，绕开本机反复报错的 ALIB 分支。这可能影响厂商附加电源策略。未新增 EC 写入。满充基数 5200 mAh 取自设计容量，不能用来推算电池健康。系统百分比与 EC 曾相差约 3 个百分点。初始 ECF2 和 _REG 错误仍可能出现。

## S4 需要整套恢复路径

原始固件有 XS3 和 _S4。原机日志有 `kPMPCIUnsupported`。**单独启用 _S3、仅设模式 25 或在没有唤醒接口的显卡上试睡，都可能黑屏或无法恢复。** 早期版本开盖误报闭合，触发睡眠后曾需强制关机。先保存工作。

### 准备兼容组件

- 基于 [nullarc PR #20 的固定版本](https://github.com/QiRanChenk/nullarc/tree/d424456ff3e1f2f1b640a620f1b32d1be865d95c)，先读[上游休眠说明](https://github.com/QiRanChenk/nullarc/blob/d424456ff3e1f2f1b640a620f1b32d1be865d95c/docs/SLEEP.md)。使用同一源码树的 PhxBringup、PhxAccel、PhxSleepPolicy 和 phxwake。测试另合入 [PR #17](https://github.com/luuumi-dev/nullarc/pull/17) 的显存预算，原 diff 的 SHA-256 为 `e4cdafa45255a2db46d2e75df59f0c43b83293afb83e3c265a0300b45ab0f5b5`。
- 测试保留 Build 34 的本机 PCI 匹配，在 `src/phxaccel/accel/phxfb.cpp` 的 `info->flags` 额外按位或 `0x02800008u`，沿用原 2× 模式修正。该修改和显存补丁是测试基线的一部分。此处不分发 GPU 二进制或 PhxAccel 源码。遵守 [nullarc 各组件许可](https://github.com/QiRanChenk/nullarc/blob/d424456ff3e1f2f1b640a620f1b32d1be865d95c/LICENSE)，其中 PhxAccel 和 NVMTLDriver 受非商业许可限制。
- 在上述源码树中对本目录的 `nullarc-n155a.patch` 先做 `git apply --check` 再应用。补丁增加仅供读取的 `debug.n155a_lid`，并调整唤醒流程。涉及上游 MIT 部分，见 [MIT 声明](LICENSE-nullarc-MIT.txt)。先检查上游脚本和本地环境，特别是 `/Users/Shared/gpu/full.sh` 及其依赖的所有权、可写权限和重启保护。上游 full.sh 会安排 4 分钟后重启，并在末尾尝试取消；如果中途退出，机器可能重启。不要让 root 执行普通用户可修改的文件。
- 按各组件的 build.sh 使用 MacKernelSDK 编译。在测试盘更新 PhxBringup。系统侧 PhxAccel 涉及 `/Library/Extensions` 及辅助内核集合，必须备份后按对应版本安装方法重建并检查实际加载 UUID。只拔 U 盘不能恢复系统侧驱动。

### 接入与验证

1. `iasl SSDT-NLID.dsl` 后放到测试盘 ACPI 目录。合并 `sleep.fragment.plist`，PhxSleepPolicy 紧随 Lilu。加入 `n155as4=1 -phxsleepnoecreg`，移除 `-v` 和 `debug=0x100`。本机保留原启动顺序，不使用 BootNext。确认已有 NVRAM 写入与恢复能力。测试期间不要改 Windows 分区。
2. Darwin 下 _LID 固定返回开盖，避免初始化阶段误报。NLST 持有原 ECMT 锁读取 LSTE 和 LIDS。低位来自 EC 0x7F 位 0，开为 1，合为 0。高一位只记录固件事件状态。**不运行监测程序时合盖不会触发睡眠。** 先仅检查 `sysctl debug.n155a_lid`，核实开合变化。原机曾有开盖后低位迟迟未更新的情况。检测不到可靠变化时停用此方案。
3. 示例目录为 `/Library/PrivilegedHelperTools/local.n155a.s4`，由 root 持有，普通用户不可写。编译以下两个程序，将它们与打过补丁的 `phxwake.sh`、本目录的 `start.sh`、`local.phxwake.plist`、`local.n155a.lid.plist` 放在示例目录，脚本和程序需可执行。只将 `local.n155a.s4.plist` 放入 `/Library/LaunchDaemons`。三个 plist 均需 root:wheel 和 0644。先检查是否已有同名服务。不要同时启用上游的启动菜单覆盖配置。

```sh
# 在本目录编译，NULLARC 指向已打补丁的源码树
clang -arch x86_64 -O2 -framework IOKit -framework CoreFoundation lid.c -o lid
clang -arch x86_64 -O2 -framework IOKit -framework CoreFoundation \
  "$NULLARC/tools/phxwake/phxwaked.c" -o phxwaked
```

4. 首次调试先关闭空闲睡眠，保持开盖和接电。检查 `debug.phxsleep_installed=1`、`debug.phxsleep_allow_s3=0`、`debug.phxfb_wake` 存在、`local.phxwake` 正在运行。检查 `pmset -g`。若之前按仓库设置了 SleepDisabled，先记录原值，准备妥当后才解除。实测两种供电配置使用 `hibernatemode 25 standby 0 powernap 0 sleep 0`。最后一个参数禁用空闲自动睡眠，手动和合盖仍可触发 S4。示例脚本不改原电源设置，未设模式 25 时只启动唤醒服务。改好模式后可用 `sudo launchctl kickstart system/local.n155a.s4` 重新检查。
5. 先验证手动睡眠，恢复时从同一个 OpenCore 启动。比对 `sysctl -n kern.bootsessionuuid`、`pgrep -x WindowServer` 和 `pmset -g log`。应看到 `Wake from Hibernate`，原窗口仍在。手动通过后再测试合盖。显卡自检期间有约两分钟保护窗口，待 `phxboot` 输出 done、`phxfb-boot=1` 且开盖持续五次采样，监测才就绪。每秒采样一次，连续四次闭合并检查输入空闲和服务状态后请求 S4。若先前出现不可靠读数，请先移走监测 plist，避免自动触发。

### 唤醒后局部闪烁

原版恢复后，静止正常，拖动 Finder 时菜单栏与 Dock 局部闪。重新发送显示模式通知、重启界面进程均未消除。该版本可单独测试 `sudo sysctl -w debug.nvaccel_surface_gpu_on=0`，改由 WindowServer 侧等待绘制完成。先记下原值，若无改善恢复原值。启动和唤醒脚本都设置该值。切换后本机拖动恢复正常，内核等待计数停止增加，未见新超时。尚未证明所有花屏都由此引起。历史日志另有 VRAM full 与 IOSurface 纹理分配失败，需单独排查。

### 回退

用未启用 S4 的恢复盘启动，保持开盖。停用新增的 `local.n155a.lid`、`local.phxwake`、`local.n155a.s4` 服务，移走新增启动项，按先前记录恢复交流和电池电源设置。恢复对应版本的 PhxAccel 与辅助内核集合，以及原 EFI/OC。单独撤销电池方案时同步移除 SSDT 与三条改名，恢复两个电池相关扩展的原启用状态。不要整分区覆盖共享 EFI。
