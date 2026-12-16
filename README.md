# Lenovo Lecoo Pro 14 2025 (N155A) — AMD Ryzen 7 H 255 / Radeon 780M Hackintosh EFI

<p align="center">
  <img src="https://img.shields.io/badge/OpenCore-1.0.8-blue.svg" alt="OpenCore">
  <img src="https://img.shields.io/badge/macOS-Tahoe%2026.6.2%20(25G83)-success.svg" alt="macOS Tahoe">
  <img src="https://img.shields.io/badge/CPU-AMD%20Ryzen%207%20H%20255%20(Zen%204)-orange.svg" alt="Ryzen 7 H 255">
  <img src="https://img.shields.io/badge/GPU-Radeon%20780M%20(RDNA%203)-red.svg" alt="Radeon 780M">
  <img src="https://img.shields.io/badge/Display-14%22%202880x1800%20120Hz%20HiDPI-brightgreen.svg" alt="Display 120Hz">
</p>

本仓库为 **联想来酷 Pro 14 2025 锐龙版（Lecoo N155A，AMD Ryzen 7 H 255 w/ Radeon 780M）** 整理并实机长期验证通过的 **macOS Tahoe `26.6.2` (`Build 25G83`, `Darwin 25.6.0 x86_64`) OpenCore `1.0.8` EFI 引导工程**。

> [!IMPORTANT]
> **开源使用前必读（架构边界与安全提示）**：
> 1. **必须先重生成 SMBIOS 三码**：本仓库全部配置文件已彻底脱敏为占位值。下载使用前请务必运行 `python3 tools/regen_smbios.py` 生成你自己的唯一序列号、MLB、UUID 与 ROM！
> 2. **EFI ≠ 全部图形加速**：Radeon 780M（RDNA 3）在 macOS Tahoe 下采用**「EFI 内核引导 + macOS 系统侧后装驱动」**双层架构。本 EFI 负责进入系统与核显内核接管（`PhxBringup` Build 48 + `PhxCPPC`），进系统桌面后还需配合 `nullarc` 系统侧组件（`PhxAccel.kext` + `NVMTLDriver.bundle` + `phxboot` / `vcnboot`）才能激活完整 Metal 3 桌面加速与 VCN 硬件解码。详见 [post_install/README_POSTINSTALL.md](post_install/README_POSTINSTALL.md)。

---

## 目录

1. [详细配置](#一-详细配置)
2. [每个驱动与补丁的作用](#二-每个驱动与补丁的作用)
3. [完善程度：硬件工作状态清单](#三-完善程度硬件工作状态清单)
4. [分项调校达到什么效果](#四-分项调校达到什么效果)
5. [整机达到什么效果](#五-整机达到什么效果)
6. [快速上手与救砖指南](#六-快速上手与救砖指南)
7. [开源致谢](#七-开源致谢)

---

## 一、 详细配置

### 1.1 目标机实测硬件与系统规格

| 硬件项目 | 实机规格 / PCI & HID 标识 | 备注 |
| :--- | :--- | :--- |
| **整机型号** | 联想来酷 Lecoo Pro 14 2025 锐龙版 (`Lecoo N155A`) | 仿白果机型 `MacBookPro16,1` |
| **系统版本** | `macOS Tahoe 26.6.2` (`Build 25G83`, `Darwin 25.6.0 x86_64`) | `FileVault: Off` |
| **处理器** | AMD Ryzen 7 H 255（Zen 4，8 核 16 线程，主频 3.8 GHz） | `RestrictEvents` 伪装处理器名 |
| **内存** | 32 GB DDR5/LPDDR5 | 实机 `0` 交换、`0` 内存压缩 |
| **核显** | AMD Radeon 780M (`pci1002,1900`, RDNA 3 / GFX1103) | BIOS UMA 显存保持 **`1GB`** |
| **内置显示屏** | 14 寸 eDP IPS (`2880×1800`, 原生支持 `120Hz`) | 默认 `1440×900 @ 120Hz` HiDPI |
| **固态硬盘** | 长江存储 `YMTC PC41Q-1TB-B` (`PCIe 4.0 x4 16.0 GT/s`) | 已开启 `TRIM Support: Yes` |
| **有线网卡** | Realtek RTL8168 千兆以太网 (`pci10ec,8168`, `en0`) | 内建全双工千兆 |
| **无线网卡 / 蓝牙** | Realtek RTL8852BE (`pci10ec,b852`, `en1`) | Wi-Fi 已修复；蓝牙当前未驱动 |
| **声卡芯片** | Realtek ALC235 (`10EC:0235`, `pci1022,15e3` HDEF) | `alcid=29` + `SimpleHDA` |
| **键鼠与触控板** | PS/2 内置键盘 + I2C HID 精密触控板 (`TPDD`, `1468×896`, `113×69mm`) | `-vi2c-force-polling` 轮询模式 |

### 1.2 BIOS 必备设置（开机按 `F2`）

- **`Secure Boot`**：`Disabled`
- **`Fast Boot`**：`Disabled`
- **`UMA Frame Buffer Size`**（`Advanced → AMD CBS → GFX Configuration`）：**保持 `1GB`**（切勿随意改大至 4G/8G，否则可能破坏 `PhxBringup` 的 BAR/系统内存映射布局）
- **`Wake on LAN / Wake on USB`**：`Disabled`

### 1.3 OpenCore `1.0.8` 配置档案说明

本包 `EFI/OC/` 目录已剔除调试期重复临时配置，仅保留以下 **3 份经过 `ocvalidate` 零错误验证** 的实用配置：

| 配置文件 | 适用场景 | 与主力配置的关键差异 |
| :--- | :--- | :--- |
| **`config.plist`** | **日常主力完整配置** | 启用 `PhxBringup` + `PhxCPPC` + `AppleALC` + `SimpleHDA`（`alcid=29`）+ `AirPort_RTW89` + 精密 `VoodooI2C` |
| **`config.rescue.plist`** | **图形/调频故障急救配置** | 禁用 `PhxCPPC`，在 `boot-args` 末尾注入 **`-phxfboff`**（并将音频切换至 `VoodooHDA_BL`），用于进桌面黑屏或异常时退回固件安全显示救回系统 |
| **`config.vhda.plist`** | **音频兼容备用配置** | 禁用 `AppleALC` + `SimpleHDA`，移除 `alcid=29`，启用 **`VoodooHDA_BL.kext`** 作为声卡兜底方案 |

### 1.4 核心 OpenCore 参数与引导参数拆解（`config.plist`）

- **Booter Quirks**（全选启用）：`AvoidRuntimeDefrag`、`DevirtualiseMmio`、`EnableSafeModeSlide`、`ProvideCustomSlide`、`RebuildAppleMemoryMap`、`SetupVirtualMap`、`SyncRuntimePermissions`。
- **Kernel Quirks**（全选启用）：`CustomSMBIOSGuid`、`DisableLinkeditJettison`、`LapicKernelPanic`、`PanicNoKextDump`、`ProvideCurrentCpuInfo`。
- **Kernel Patches（共计 27 条 Zen 4 / Tahoe 适配补丁，其中 24 条启用，3 条按版本互斥禁用）**：
  - 含 `algrey` 系列核心定核与 CPUID/MSR 绕过补丁、`Goldfish64 / algrey` Bypass GenuineIntel check panic、**`CaseySJ` `probeBusGated` (Disable 10-bit tags, 26.0+)**、**`laobamac` `thread_invoke / thread_dispatch` 非单调时间修复 (26.4+)** 及 **`Shaneee / Zormeister` `_mtrr_update_action` PAT 修复 (15.0+)**。
  - 注：`IOPCIIsHotplugPort`（AM5 专用）与低版本 PAT 补丁默认设为 `Disabled`。
- **NVRAM 关键注入**：
  - `4D1FDA02-38C7-4A6A-9CC6-4BCCA8B30102`：注入 `revcpu=1`、`revcpuname="AMD Ryzen 7 H 255 w/ Radeon 780M Graphics"`、`revpatch="sbvmm,cpuname"`（配合 `RestrictEvents` 修复系统“关于本机”处理器名称与 OTA/部分检测）。
  - `7C436110-AB2A-4BBB-A880-FE41995C9F82`：
    - `csr-active-config`: `7F080000`（允许加载 `nullarc` / 未签名内核扩展至 AuxKC 与用户态组件）
    - `prev-lang:kbd`: `zh-Hans:252`（默认简体中文界面与输入法）
    - **`boot-args` 逐项解析**：
      - `-v keepsyms=1 debug=0x100 msgbuf=1048576`：开机跑码输出与完整内核符号/缓存区，方便排错（彻底稳定后可删除 `-v` 实现静默启动）
      - `revpatch=cpuname,sbvmm`：`RestrictEvents` 处理器名称及虚拟机模式补丁参数
      - `ipc_control_port_options=0 amfi=0x80 amfi_get_out_of_my_way=0x1 -amfipassbeta`：放宽 macOS Tahoe 严格 AMFI 校验以便注入 GPU 插件，配合 `AMFIPass` 保活系统应用签名检查
      - `-no_compat_check`：跳过 SMBIOS 机型/版本兼容硬拦截
      - `-vi2c-force-polling`：强制 `VoodooI2C` 启用轮询模式适配本机 `TPDD` 触控板
      - `agdpmod=vit9696 phxdebug=1`：`PhxBringup` 显示策略及调试属性暴露参数
      - `wujiexhci=1`：`WujieXhciIntx` 开启 Zen 4 xHCI INTx 中断模式参数
      - `ryzenidle=1`：`AMDRyzenCPUPowerManagement` 闲置电源特性参数
      - `-owlyeb1off`：禁用 `AirPort_RTW89` 中特定实验性特征开关以保障日常稳定
      - `alcid=29`：为 `AppleALC` + `SimpleHDA` 注入 Realtek ALC235 对应 Layout ID `29`
- **Misc Security & Debug**：
  - `SecureBootModel = Disabled`、`Vault = Optional`、`ScanPolicy = 0`、`DmgLoading = Signed`、`AllowSetDefault = True`。
  - 发布版中已将 `Misc → Debug → Target` 调整为 **`0`**，避免日常每次重启在 ESP 分区根目录反复写入 `256 KB` 的 `opencore-*.txt` 日志；排障时改回 `67` 即可重开文件日志。

---

## 二、 每个驱动与补丁的作用

### 2.1 ACPI 补丁（`EFI/OC/ACPI/`）

| 文件名 | 默认状态 | 来源 / 作用说明 |
| :--- | :---: | :--- |
| **`SSDT-EC.aml`** | ✅ 启用 | 向 macOS 暴露安全虚拟嵌入式控制器 `EC`，**保留并避开破坏主板原生 `H_EC`**（取代曾触发 `BAT0` 报错的桌面通用 `SSDT-EC-USBX-AMD.aml`） |
| **`SSDT-USBX.aml`** | ✅ 启用 | 注入 macOS USB 端口电源属性（供电电流上限与唤醒电流参数），满足 AppleBusPowerController 要求 |
| **`SSDT-CPUR.aml`** | ✅ 启用 | 修复 AMD Zen 4 主板 ACPI CPU 对象命名/属性，确保内核正常映射逻辑核心拓扑 |
| **`SSDT-ALIB.aml`** | ⏸️ 备用禁用 | 来自 `nullarc` 的 ALIB 电源事件补丁；本机安装与日常实测直接禁用可避免 `AE_AML_NO_RETURN_VALUE` 刷屏，特定外接供电调试可按需开启 |
| **`SSDT-USB-Reset.aml`** | ⏸️ 备用禁用 | 重设主板原生 USB Hub 状态；本机 4 控制器总计仅 10 端口未超 15 端口上限，禁用时原生口枚举正常 |

### 2.2 UEFI 驱动与工具（`EFI/OC/Drivers/` & `Tools/`）

| 文件名 | 默认状态 | 作用说明 |
| :--- | :---: | :--- |
| **`HfsPlus.efi`** | ✅ 启用 | 读取 HFS+ 格式分区（macOS 恢复分区与旧安装卷支持） |
| **`OpenRuntime.efi`** | ✅ 启用 | OpenCore 核心内存映射、NVRAM 与系统引导运行时服务补丁（必选） |
| **`ResetNvramEntry.efi`** | ✅ 启用 | 在 OpenCore Picker 菜单中提供一键清空/重置 NVRAM 入口 |
| **`OpenCanopy.efi`** | ⏸️ 备用禁用 | OpenCore 图形化主题引导界面驱动（默认使用稳定快捷的文本菜单 `Builtin`） |
| **`OpenShell.efi`** | ✅ 工具栏可见 | 内置 UEFI Shell，用于脱机状态下应急改名或还原 `/OC_Backups/` 中的失效 Kext |

### 2.3 内核驱动 Kexts（`EFI/OC/Kexts/`，共 21 启用 + 5 备用）

#### A. 系统基础、AMD 平台与核心补丁
| 驱动包 | 版本 / ID | 默认状态 | 具体作用 |
| :--- | :--- | :---: | :--- |
| **`Lilu.kext`** | `1.7.2` (`as.vit9696.Lilu`) | ✅ 启用 | 一切内核扩展的基石注入引擎 |
| **`VirtualSMC.kext`** | `1.3.8` (`as.vit9696.VirtualSMC`) | ✅ 启用 | 模拟 Apple SMC 系统管理控制器，提供内核启动所需认证与传感器骨架 |
| **`AMFIPass.kext`** | `1.4.1` (`com.dhinakg.AMFIPass`) | ✅ 启用 | 在启用 `amfi=0x80` 让 `nullarc` / `NVMTLDriver` 注入 `WindowServer` 的同时，维持 Chrome/Electron/系统核心组件的签名兼容性 |
| **`RestrictEvents.kext`** | `1.1.6` (`as.vit9696.RestrictEvents`) | ✅ 启用 | 阻断不兼容机型报错弹窗，配合 `NVRAM` 完成 `AMD Ryzen 7 H 255` CPU 名称显示及 `sbvmm` 软件更新策略补丁 |
| **`AppleMCEReporterDisabler.kext`** | `1.2` (`org.xlnc.disabler.MCEReporter`) | ✅ 启用 | 屏蔽 AMD CPU 上触发崩溃的 Apple 双路 MCE 错报守护进程（必选） |
| **`ForgedInvariant.kext`** | `1.5.0` (`org.ChefKiss.ForgedInvariant`) | ✅ 启用 | 同步 AMD 多核不随频率稳定的时间戳计数器（TSC），消除系统时间漂移与音视频抽搐 |
| **`AMDRyzenCPUPowerManagement.kext`** | `0.7.2` (`wtf.spinach.AMDRyzenCPUPowerManagement`) | ✅ 启用 | 为 Ryzen Zen 4 提供处理器电源状态及功耗/温度遥测支持（配合 `ryzenidle=1`） |
| **`NVMeFix.kext`** | `1.1.3` (`org.acidanthera.NVMeFix`) | ✅ 启用 | 修复非苹果原生 NVMe SSD（长江存储 `YMTC PC41Q`）的 APST 低功耗状态管理与队列兼容性 |
| **`WujieXhciIntx.kext`** | `1.0.0` (`local.wujie.WujieXhciIntx`) | ✅ 启用 | 针对 AMD Zen 4 xHCI 控制器切换为 INTx 中断模式，稳定解决 USB 启动掉盘及卡死 `validate_root_image` 问题 |

#### B. 核显接管与 Zen 4 CPPC 调频（本机核心定制）
| 驱动包 | 版本 / ID | 默认状态 | 具体作用 |
| :--- | :--- | :---: | :--- |
| **`PhxBringup.kext`** | `1.0.0` Build 48 (`org.drip.PhxBringup`) | ✅ 启用 | **已融合 `luuumi-dev/nullarc` PR #17 与 4G 预算改造**：加载 780M PSP/SMU/GFX/VCN 固件接口，提供 **1024 MiB CPU 可见显存池 + 3840 MiB Hi 池 + 2048 MiB GTT**，并将全局分配上限设为 `debug.phx_mem_cap_mb = 6144`（同时暴露 SMU 动态调频、GFXOFF、MMVM 与 VCN 4.0.2 控制节点） |
| **`PhxCPPC.kext`** | `1.0.2` (`org.drip.PhxCPPC`) | ✅ 启用 | **合入 `nullarc` PR #21 自主变频驱动**：允许 macOS 按 `epp`（默认引导安全只读，后装脚本在首帧亮屏后写入 `epp=128` 均衡策略）控制 Zen 4 核心主动降频与睿频，显著降低待机空载功耗 |

#### C. 网络（含 Wi-Fi 专项魔改修复）与声卡
| 驱动包 | 版本 / ID | 默认状态 | 具体作用 |
| :--- | :--- | :---: | :--- |
| **`IOSkywalkFamily.kext`** | `1.0` (`com.apple.iokit.IOSkywalkFamily`) | ✅ 启用 | 为非原生无线驱动回填 macOS 14/15/26 所需的经典 Skywalk 网络栈 |
| **`IO80211FamilyLegacy.kext`** | `12.0` (`com.apple.iokit.IO80211FamilyLegacy`) | ✅ 启用 | 为 `AirPort_RTW89` 提供传统 Apple80211 接口支持 |
| **`AirPort_RTW89.kext`**<br>↳ `AirPortRTW89Front.kext`<br>↳ `OwlyAirLinkBridge.kext` | `0.7.1` (`com.rtw89.driver`)<br>`0.7.1` (`com.rtw89.front`)<br>`0.1.0` (`com.owly.airlink.eventbridge`) | ✅ 启用 | **驱动原厂 RTL8852BE Wi-Fi 6，且在本机进行了重要源码级修复（对比上游原版 `9470f4e`）**：<br>1. 修复 `decodeHostAssoc()` 允许 `WPA_PSK \| WPA2_PSK` 混合认证掩码（解决家用电信/光猫混合路由静音拒连问题）；<br>2. 实现 IEEE 802.11i **TKIP 组播密钥（GTK）协商与完整软件加解密**（Phase 1/2 混合、RC4、CRC32 ICV、Michael MIC 与防重放 TSC），实现兼容 `WPA/WPA2 Personal` 混合 AP 与手机热点的全场景高速稳定上网 |
| **`RealtekRTL8111.kext`** | `3.0.4` (`com.insanelymac.RealtekRTL8111`) | ✅ 启用 | 驱动板载 Realtek RTL8168 千兆有线网口（`en0`） |
| **`AppleALC.kext` + `SimpleHDA.kext`** | `1.9.8` + `1.0.2` (`cn.laobamac.SimpleHDA`) | ✅ 启用 | 针对 macOS Tahoe 移除原生 `AppleHDA` 的联合音频驱动方案：由 `SimpleHDA` 提供 HDA 引擎、`AppleALC` 按 `alcid=29` 注入 ALC235 节点路径，系统内建扬声器与内置麦克风通道均正常注册 |

#### D. 键盘、亮度键与 I2C 精密触控板（含防跳动专项改造）
| 驱动包 | 版本 / ID | 默认状态 | 具体作用 |
| :--- | :--- | :---: | :--- |
| **`VoodooI2C.kext`**<br>↳ `VoodooI2CServices.kext`<br>↳ `VoodooGPIO.kext`<br>↳ `VoodooInput.kext` | `2.9.1` (`com.alexandred.VoodooI2C`)<br>`1.0` / `1.1` / `1.1.6` | ✅ 启用 | **在本机进行了两项源码级深度修复**：<br>1. 新增 `startWithoutRegister()` 修复基类过早注册引发的 `VoodooInput` 匹配竞态，配合 `-vi2c-force-polling` 稳固加载 `TPDD`；<br>2. 内置 `TouchpadPrecisionFilter` 定点滤波器：8× 亚像素坐标汇报（`11744×7168`）、速度自适应 EMA 平滑、ClickPad 按压/弹回零突变锚定状态机、真实 `isPhysicalButtonDown` 传递及修复单指误判 `Thumb` 缺陷 |
| **`VoodooI2CHID.kext`** | `1.0` (`com.alexandred.VoodooI2CHID`) | ✅ 启用 | 接管 I2C-HID 协议触控板卫星驱动 |
| **`VoodooPS2Controller.kext`**<br>↳ `VoodooPS2Keyboard.kext` | `2.3.7` (`as.acidanthera.voodoo.driver.PS2Controller`) | ✅ 启用 | 驱动笔记本内置 PS/2 键盘；已**禁用**内置的 `VoodooInput`、`PS2Mouse` 与 `PS2Trackpad` 子插件，彻底规避与 I2C 触控板双 `VoodooInput` 冲突 |
| **`BrightnessKeys.kext`** | `1.0.3` (`as.acidanthera.BrightnessKeys`) | ✅ 启用 | 修复内置 eDP 面板 F5/F6 屏幕亮度调节快捷键（ADB 键码映射） |

#### E. 库内备用但默认禁用的驱动（`Enabled = False`）
| 驱动包 | 版本 | 保留原因 / 何时启用 |
| :--- | :--- | :--- |
| **`VoodooHDA_BL.kext`** | `3.7.1` | 万能 HDA 声卡兜底驱动；在 `config.vhda.plist` 及 `config.rescue.plist` 中默认启用 |
| **`SMCBatteryManager.kext`** | `1.3.8` | 笔记本电池电量读取插件；因本机未定制 `BAT0` DSDT 补丁前直接启用会引发 `H_EC.BAT0` ACPI 刷屏阻塞，**当前默认禁用** |
| **`XhciNudge.kext`** | `1.0.0` | 旧版 USB 启动卡死防呆驱动；本机已采用更先进的 `WujieXhciIntx.kext`，留作历史兜底备选 |
| **`AirportRTW.kext`** | `2.3.3` | 另一支 Realtek Wi-Fi 驱动路线；实测本卡稳定性不如魔改版 `AirPort_RTW89`，留作对照备份 |
| **`USBToolBox.kext`** | `1.2.0` | 留作占位，供你在 Windows 下自制生成专机 `UTBMap.kext` 后配对开启 |

---

## 三、 完善程度：硬件工作状态清单

> 同型号的另一台机器在 Tahoe 26.7.4 上验证了电池读数、合盖 S4 和唤醒后显示同步。见[实验记录与源码](post_install/n155a-s4/README.md)。测试使用不同的 nullarc 构建，下表仍描述本仓库默认配置。

> 以下清单**严格基于 Lecoo N155A 在 macOS Tahoe `26.6.2` 下的实际验证结果整理**，如实写明支持情况与已知局限：

| 硬件模块 | 状态 | 实机验证详情 |
| :--- | :---: | :--- |
| **CPU 与内存调度** | ✅ **正常工作** | 8 核 16 线程正常识别，`PhxCPPC` 支持自主调频均衡（`epp=128`），32 GB 内存零交换运行 |
| **Radeon 780M 核显** | ✅ **正常工作** *(需后装)* | 配合 `PhxAccel` + `NVMTLDriver` 后开启 **Metal 3 加速**、显存预算 `4 GB`（内核 `1G vis + 3.75G hi`）、SMU 动态调频 + GFXOFF + GC11.0.1 时钟门控 |
| **内置 14" 显示屏** | ✅ **正常工作** *(需后装)* | 修正物理 EDID 后原生识别 `2880×1800`，默认开启 `1440×900 @ 120Hz` Retina HiDPI，F5/F6 亮度键正常 |
| **VCN 4.0.2 视频硬解** | ✅ **正常工作** *(需后装)* | 配合 `vcnboot` 与 `libphxdec_hevc.dylib` 实现 **H.264 (`avc1`) / HEVC (`hvc1`) / AV1 (`av01`)** VCN 硬解；Chrome 播放零丢帧；VP9 等不在硬件解码列表的格式走原生软解 |
| **NVMe 固态硬盘** | ✅ **正常工作** | 长江存储 `YMTC PC41Q-1TB-B` (`PCIe 4.0 x4`) 原生驱动，`TRIM Support: Yes`，`512 MiB` 顺序写 `3.15 GB/s` |
| **板载有线网卡** | ✅ **正常工作** | Realtek RTL8168 千兆全双工自适应（`1000baseT`） |
| **原厂 Wi-Fi 6 (RTL8852BE)** | ✅ **正常工作** | 经混合认证与 TKIP GTK 软件解密补丁改造后，支持 2.4G/5G (`802.11ax`, 80MHz)、纯 WPA2 热点及家里 `WPA/WPA2 Personal` 混合光猫 |
| **I2C 精密触控板与键盘** | ✅ **正常工作** | 定位稳定不跳动、ClickPad 按下不飘、原生双指/多指/三指拖拽与 PS/2 内置键盘、亮度键均正常 |
| **USB-A 原生接口** | ✅ **正常工作** | 通过 `WujieXhciIntx` + `SSDT-USBX` 正常工作 |
| **板载声卡与麦克风 (ALC235)** | ⚠️ **核心设备已识别** | `AppleALC + SimpleHDA + alcid=29` 已正常注册 `内建扬声器`（2ch 44.1kHz）与 `内建麦克风 / 线路输入`；若遇到特定机型耳机孔切换差异，可一键切换 `config.vhda.plist` 兜底 |
| **内置摄像头 / 数字麦** | ⚠️ **有限支持 / 未逐项实测** | USB 摄像头在内核期有被总线枚举，暂未在桌面通话软件做长时帧率回归；音频输入目前走 ALC235 模拟麦路径，未注入实验性的 `AMDMicrophone.kext` |
| **外接 HDMI / Type-C 显示输出** | ⚠️ **未在主力配置完备验证** | 本套稳定配置主攻内置 14" eDP 单屏 120Hz 与防黑屏保护，外接扩展双屏需结合上游 `nullarc` `hdmi-fb2` 实验方案单独测试 |
| **电池百分比显示** | ❌ **当前已禁用** | 因 `H_EC.BAT0` ACPI 方法兼容性问题暂禁用 `SMCBatteryManager.kext`（目前按无电池台式供电策略稳定运行） |
| **板载 RTL8852BE 蓝牙** | ❌ **不可用** | USB 总线上无有效蓝牙 HCI 控制器响应（系统上报 `0xE00002C7` 报错且引起后台 `bluetoothd` 周期 XPC 重连）；需要蓝牙请改用免驱 USB 蓝牙适配器或更换 Intel AX210 |
| **系统深度睡眠 / 合盖唤醒** | ❌ **不支持（已主动禁用）** | RDNA 3 `nullarc` 当前无法在 S3/S0ix 唤醒后无损恢复 GPU 与帧缓冲上下文，已设 `SleepDisabled = 1 / hibernatemode = 0 / sleep = 0`；离席请使用锁屏或关机 |
| **USB4 与苹果生态接力** | ❌ **不支持** | AMD USB4 控制器无驱动；受限于缺失蓝牙与非原生博通无线卡，AirDrop / 接力 / 通用控制 / Apple Watch 解锁不可用 |

---

## 四、 分项调校达到什么效果

经过多轮实机采样、`sysctl` 监控与压力复核，各模块调校后的实际量化效果如下：

1. **780M 图形与多进程稳定性**：
   - **显存预算扩容**：`PhxBringup Build 48` 提供 `1024 MiB` CPU 可见池 + `3840 MiB` Hi 池 + `2048 MiB` GTT（全局总配额 `6144 MiB`），减少浏览器与桌面合成纹理分配失败；
   - **应用闪退精准隔离**：通过在 `nvrm610.conf` 限定 `[Preview,qlmanage,QuickLookUIService,QQ,QQEXDOC]` 启用 `Wave32 + NVMTL_ALLOW_NN=1`，实测跑通 `MPSCNNConvolution`（`157.2 ms`）与 `Vision` 文字识别（`VNRecognizeTextRequest`），使 `QQ.app` 及“预览”看图识字不再因断言崩溃，同时让 `WindowServer` 继续保持稳定配置。
2. **VCN 4.0.2 视频硬件解码效果**：
   - 在 Chrome 播放视频时，经 `sample` 调用栈与 `sysctl` 实测确认完整走通 **`VTDecompressionSession → libphxdec_hevc.dylib → libvulkan_radeon_vcn.dylib → 内核 VCN`**；
   - 实时遥测 `submits` 约 **`32 submits/s`** 稳步递增，`stuck 0 (times 0)`、`lost fences 0`、`longest pending 6 ms`、`mmvm fault 0`、`iop_vsync_late 0`；
   - 播放期间整机 CPU 空闲率维持 **`92.4%`**（Chrome GPU 仅 ~`7.8%–9.5%`，Renderer ~`5.3%–5.8%`），核显频率 `800–1024 MHz`，核显/SoC 温度控制在 **`44–47°C`**，整机插座功耗仅约 **`17–24W`**。
3. **Zen 4 `PhxCPPC` 能效调频效果**：
   - 启用 `debug.phx_cppc_enable=1`（`min=-2, max=-2, epp=128` 均衡调度）后，告别了无 CPPC 驱动时轻载拉满高频的空耗现象：实测桌面空载 **`core_mw_avg` 降至 `2.23W`**、**`apu_mw` 降至 `6.67W`**，整机凉爽安静。
4. **触控板精准防跳动效果**：
   - 采用 8× 亚像素虚拟映射与 ClickPad 状态机后，完全消除低速微调阶跃感、单指点击光标下沉/回弹跳动与假 Force Touch 误触发，日常精确点击小按钮与双指/三指手势顺滑跟手。
5. **原厂 RTL8852BE Wi-Fi 实测表现**：
   - `802.11ax` 5GHz（80MHz 频宽，Country Code `CN`）成功稳定关联 `WPA/WPA2 Personal` 混合家用光猫，实测连接速率达 **`432 Mbps`（MCS 4）** 以上，信号 `-57 dBm / -95 dBm`，SSH 大文件传输速率超过 `10 MB/s`。
6. **磁盘与开机防呆保护**：
   - `YMTC PC41Q-1TB-B` `512 MiB` 顺序写入 **`3.15 GB/s`（`0.17s`）**；
   - 配合 `phxboot.sh` 自带 **65 秒零帧熔断保护** 与 **WindowServer 连续挂起自动回退机制**，即使异常启动也会自动切回固件安全画面而非死锁砖机。

---

## 五、 整机达到什么效果

概括而言，完成本 EFI 与 `post_install` 协同部署后，这台 **Lecoo N155A (Ryzen 7 H 255 + 32GB + Radeon 780M)** 已从早期“能开机但无加速、无硬解、连不上家里路由、触控板乱跳、待机功耗爆表、看图程序闪退”的半残状态，蜕变为一台**完整可用的 macOS Tahoe 高刷新率主力开发/办公工作站**：

- **日常主力可用度极高**：14 寸 2.8K `120Hz` Retina HiDPI 细腻顺滑，Metal 3 桌面合成、浏览器在线 4K/高清硬解播放、微信/QQ（含图片查看与识字）、终端开发、SSH/组网工具、多账号切换等核心场景全部丝滑无卡顿，CPU 长期处于 90%+ 空闲与 ~`40–47°C` 低温区，待机功耗极低。
- **工程化防砖安全系数高**：ESP 内配套双层恢复策略（`config.rescue.plist` 应急引导 + 系统侧 `phxboot-off` / `cppc-off` / `vcnup/off` 一键旁路），折腾升级不易失联变砖。
- **使用定位建议**：由于**没有板载蓝牙、没有电池电量百分比显示、且不支持深度睡眠唤醒**，整机最适合作为**插电桌面办公、写代码、影音娱乐的固定/半固定高性能 黑苹果主机**；如果你需要频繁合盖揣包通勤、使用蓝牙耳机/键鼠且离电精准管理电量，建议至少外插一个免驱 USB 蓝牙接收器（或改换 Intel AX210 无线网卡）并严格以关机/锁屏替代休眠。

---

## 六、 快速上手与救砖指南

### 第 1 步：克隆仓库并重构本机唯一三码（必须执行）

```bash
git clone https://github.com/iicto/Lecoo-N155A-2025-AMD-Hackintosh.git
cd Lecoo-N155A-2025-AMD-Hackintosh
python3 tools/regen_smbios.py
```

### 第 2 步：Windows 前置自检与定制提示

- 以管理员权限运行 `post_install/windows_precheck.ps1`，确认磁盘 ESP 分区容量、Secure Boot 已关闭及硬件 ID 一致性；
- 如打算长期使用并开放电池/全套自定义 USB 映射，建议自行用 [SSDTTime](https://github.com/corpnewt/SSDTTime) 与 [USBToolBox](https://github.com/USBToolBox/tool) 根据本机 DSDT 定制专属 `UTBMap.kext` 与 `BAT0` 补丁。

### 第 3 步：制作安装盘并写入 EFI

1. 将本仓库完整 `EFI/` 文件夹复制进 FAT32 格式的 ESP 分区根目录（确保结构为 `/EFI/BOOT` 与 `/EFI/OC`，建议拷贝后清理 FAT32 下的 `._*` 隐藏文件）。
2. BIOS 关闭 `Secure Boot`、`Fast Boot`，确认 `UMA` 为 **`1GB`**。
3. 装机阶段**先将启动 U 盘插到机身原生 USB-A 接口**（切勿插 USB4 / Type-C 口）；进入 OpenCore Picker 后先执行一次 `Reset NVRAM`，再进入 macOS Tahoe `26.6.2` 安装器完成安装。

### 第 4 步：进桌面完成核显/VCN 后装与防休眠配置

1. 按 [post_install/README_POSTINSTALL.md](post_install/README_POSTINSTALL.md) 部署系统侧 `nullarc` / `PhxAccel` / `NVMTLDriver` 及 VCN 组件；
2. 开启 **系统设置 → 用户与群组 → 自动登录**，并在 **辅助功能 → 显示** 中按需打开“降低透明度”；
3. 在终端执行一键电源防休眠配置与状态巡检：
   ```bash
   chmod +x post_install/post_install_mac.sh
   ./post_install/post_install_mac.sh --apply-pm
   ```

### 第 5 步：极端情况急救（黑屏 / 开机异常）

- **情况 A（刚更新系统侧显卡配置后黑屏）**：开机调出 OpenCore Picker，选择 **`config.rescue.plist`**（或直接在另一系统/恢复终端下删除 `/Users/Shared/gpu/phxboot-m2` 并创建 `/Users/Shared/gpu/phxboot-off`，执行 `nvram -d phxfb-boot`）即可退回基础帧缓冲救回桌面。
- **情况 B（替换某单个 Kext 失误导致无法引导）**：按规范保留的 `.working_bak` 副本可在 OpenCore 内置 `OpenShell.efi`、Windows PE 或恢复终端中直接改名覆写回原 `.kext` 秒级还原。

---

## 七、 开源致谢

本项目能够成功跑通 macOS Tahoe `26.6.2` 与 Radeon 780M 完整硬件加速，离不开以下优秀开源社区与开发者的付出：

- [Acidanthera](https://github.com/acidanthera) (`OpenCore`、`Lilu`、`VirtualSMC`、`RestrictEvents`、`NVMeFix`、`AppleALC`、`VoodooPS2Controller`、`BrightnessKeys`)
- [AMD-OSX / AMD_Vanilla](https://github.com/AMD-OSX/AMD_Vanilla) & `laobamac` / `Shaneee` / `CaseySJ` / `Visual`（AMD Zen 4 与 macOS Tahoe 26.x 内核补丁、`SimpleHDA`）
- [luuumi-dev/nullarc](https://github.com/luuumi-dev/nullarc)、[QiRanChenk/nullarc](https://github.com/QiRanChenk/nullarc) 与 [izerok](https://github.com/izerok)（Radeon 780M RDNA 3 加速、VCN 硬解与 CPPC 调度基础设施）
- [FranciumOS-org/AirPort_RTW89](https://github.com/FranciumOS-org/AirPort_RTW89)（Realtek `rtw89` macOS 原生无线网卡移植）
- [VoodooI2C](https://github.com/VoodooI2C/VoodooI2C)（I2C 精密触控板开源驱动架构）
- [ChefKissInc / ForgedInvariant](https://github.com/ChefKissInc/ForgedInvariant)、[AMDRyzenCPUPowerManagement](https://github.com/trulyspinach/SMCAMDProcessor)、[RealtekRTL8111](https://github.com/Mieze/RTL8111_driver_for_OS_X)、[AMFIPass](https://github.com/dhinakg)
