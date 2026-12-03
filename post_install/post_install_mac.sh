#!/usr/bin/env bash
# Lecoo N155A (Ryzen 7 H 255 + Radeon 780M) macOS Tahoe 26.6.2
# 装机后核显、VCN、CPPC、存储状态验收与电源防死机配置脚本

set -euo pipefail

echo "============================================================"
echo " Lecoo N155A — macOS Tahoe 26.6.2 装机后状态验收与调优助手"
echo "============================================================"

echo -e "\n[1] 系统版本与内核:"
sw_vers
uname -a

echo -e "\n[2] 检查 PhxBringup.kext 与显卡状态:"
if ioreg -l | grep -q "phx-build"; then
    echo "  [OK] PhxBringup.kext 已加载:"
    ioreg -l | grep -E "phx-build|PhxAMDFB|PhxFB" | head -n 10 || true
else
    echo "  [WARN] 未检测到 phx-build，请确认 EFI/OC/Kexts/PhxBringup.kext 已启用且 boot-args 含 phxdebug=1"
fi

echo -e "\n[3] 检查 GPU 合成、VCN 硬解与 CPPC 调度状态:"
sysctl debug.nvaccel_iop_ok debug.phxvcn debug.phxmmvm debug.phx_pm_mode debug.phx_pm_gfxoff debug.phx_cppc_enable debug.phx_cppc_epp 2>/dev/null || echo "  (部分 sysctl 尚未就绪，需先完成系统侧 nullarc / vcnup 部署)"

echo -e "\n[4] 检查 phxboot 与 vcnboot 日志末尾:"
if [[ -f /var/log/phxboot.log ]]; then
    tail -n 12 /var/log/phxboot.log
else
    echo "  (/var/log/phxboot.log 尚不存在，需先部署系统侧 nullarc)"
fi
if [[ -f /var/log/vcnboot.log ]]; then
    tail -n 6 /var/log/vcnboot.log
fi

echo -e "\n[5] 检查 NVMe TRIM 状态 (YMTC PC41Q):"
system_profiler SPNVMeDataType 2>/dev/null | grep -E "Model|TRIM Support" || true

echo -e "\n[6] 检查已加载核心 Kexts:"
kmutil showloaded --list-only 2>/dev/null | grep -E "Lilu|VirtualSMC|AMFIPass|PhxBringup|PhxAccel|PhxCPPC|AppleALC|SimpleHDA|RTL8111|WujieXhci|NVMeFix|RTW89|VoodooI2C" || true

if [[ "${1:-}" == "--apply-pm" ]]; then
    echo -e "\n==> 正在关闭系统休眠与深度睡眠（防止 S3/S0ix 唤醒引发核显黑屏或死机）..."
    sudo pmset -a sleep 0 hibernatemode 0 standby 0 autopoweroff 0 displaysleep 0
    echo "  [OK] 当前 pmset 配置:"
    pmset -g
else
    echo -e "\n提示："
    echo "  • 运行 '$0 --apply-pm' 可一键关闭系统深度睡眠/休眠（强烈推荐）。"
    echo "  • 建议在「系统设置 → 辅助功能 → 显示」中开启「降低透明度」，并确保系统登录设为自动登录。"
    echo "  • 救砖开关：sudo touch /Users/Shared/gpu/phxboot-off && sudo nvram -d phxfb-boot"
fi
