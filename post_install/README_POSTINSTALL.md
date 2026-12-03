# 系统侧后装组件说明（为何仅有 EFI 无法自动开启 780M Metal 3 与 VCN 硬解）

在 macOS Tahoe `26.6.2` 下，Radeon 780M (`1002:1900`, RDNA 3 / GFX1103) 的图形加速采用**「EFI 内核引导 + macOS 系统侧后装驱动与用户态守护」**双层架构：

1. **EFI 引导层**（本仓库 `EFI/` 已完整配备）：
   - `PhxBringup.kext`（Build 48）：负责设备显存池预算（1024 MiB vis + 3840 MiB hi，全局上限 `debug.phx_mem_cap_mb = 6144`）、SMU 通信及内核侧内存/队列接口；
   - `PhxCPPC.kext`（v1.0.2）：负责 AMD Zen 4 CPPC 自主动态调频接口（默认开机只读，需用户态激活）。

2. **macOS 系统侧后装层**（基于开源社区上游 [luuumi-dev/nullarc](https://github.com/luuumi-dev/nullarc) 与前沿分支 [QiRanChenk/nullarc](https://github.com/QiRanChenk/nullarc) 生态，因体积及许可协议限制未打包大体积二进制入本库）：
   - `/Library/Extensions/PhxAccel.kext`（由系统构建进入 Auxiliary Kernel Collection，提供 `NMXAccel`、`PhxAMDFB` 与 `PhxAGDC`）；
   - `/System/Library/CoreServices/CoreTypes.bundle/Contents/Library/PhxGPU/NVMTLDriver.bundle`（Metal 3 转译插件 + Mesa RADV Vulkan ICD + `libphxdec_hevc.dylib` / `libvulkan_radeon_vcn.dylib`）；
   - `/Users/Shared/gpu/` 与 `LaunchDaemons`（`local.phxboot.plist` / `local.vcnboot.plist`）：负责在登录前接管 GPU 队列、激活 `debug.phx_pm_mode=2` + `debug.phx_pm_gfxoff=1` + `gpucg.sh`、启用 `PhxCPPC`（`epp=128`）以及拉起 `vcn_up.sh` 开启 VCN 4.0.2 硬解。

---

## 后装调试要点参考

1. **防黑屏与自动登录**：
   - 安装 `nullarc` 启用 `--windowserver`（M2 面板接管模式）前，务必在 `系统设置 → 用户与群组` **开启自动登录**，防止登录页提前打开未经武装的面板；
   - 运行 `./post_install_mac.sh --apply-pm` 关闭系统休眠与深度睡眠（防止唤醒时 GPU 上下文失效）。

2. **解决 `Preview` / `QuickLook` / `QQ` 等图像识别进程因 NN 计算闪退**：
   - 在 RDNA 3 上，`MPSNeuralNetwork`（Vision 文字识别/图像分析）默认会因 Wave64 限制触发断言崩溃；
   - 配合支持段落隔离的 `NVMTLDriver` 构建，在 `nvmtl/nvrm610.conf` 中参考 `configs/nvrm610.conf.example` 配置 `[Preview,qlmanage,QuickLookUIService,QQ,QQEXDOC]` 段落注入 `NVMTL_COMPUTE_WAVE_SIZE=32` 与 `NVMTL_ALLOW_NN=1`，可在不影响 `WindowServer` 稳定性的前提下恢复以上应用的识别能力；
   - 同时保留 `configs/nvmtl-allow.txt.example` 中对 `-mediaanalysisd`、`-photoanalysisd`、`-Spotlight` 的屏蔽，避免后台相册/聚焦拉起大型神经网络挂死 GPU。

3. **开启 `PhxCPPC` 与 GPU 时钟门控**：
   - 确认桌面首帧输出后，在开机守护中触发：
     ```bash
     sysctl -w debug.phx_pm_mode=2 debug.phx_pm_gfxoff=1
     /usr/local/libexec/gpucg.sh all
     sysctl -w debug.phx_cppc_enable=1 debug.phx_cppc_min=-2 debug.phx_cppc_max=-2 debug.phx_cppc_epp=128 debug.phx_cppc_apply=1
     ```
   - 若遇到显卡初始化异常或黑屏，可通过 `config.rescue.plist`（含 `-phxfboff`）或创建开关文件 `/Users/Shared/gpu/phxboot-off`、`/Users/Shared/gpu/cppc-off`、`/Users/Shared/gpu/vcnup/off` 一键退回安全模式。
