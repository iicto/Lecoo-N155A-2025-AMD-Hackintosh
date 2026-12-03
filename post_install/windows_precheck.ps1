<#
.SYNOPSIS
    Lecoo N155A (Ryzen 7 H 255 + Radeon 780M) 黑苹果安装前 Windows 侧检查脚本
    只读采集：触控板硬件 ID、蓝牙 USB ID、磁盘与 ESP 分区容量、SecureBoot 状态。
#>

Write-Host "======================================================" -ForegroundColor Cyan
Write-Host " Lecoo N155A 黑苹果前置体检 (Windows 只读采集)" -ForegroundColor Cyan
Write-Host "======================================================" -ForegroundColor Cyan

Write-Host "`n[1] 触控板 / I2C / HID 设备:" -ForegroundColor Yellow
Get-CimInstance Win32_PnPEntity | Where-Object {
    $_.DeviceID -like "ACPI\*" -or $_.DeviceID -like "HID\*" -or $_.Name -match "Touchpad|I2C|Mouse|Trackpad|HID"
} | Where-Object { $_.Name -match "I2C|Touch|HID|Mouse|ELAN|SYNA|GXTP|MSFT" } |
    Select-Object Name, DeviceID, Status | Format-Table -AutoSize

Write-Host "`n[2] 蓝牙 USB 控制器 VID/PID:" -ForegroundColor Yellow
Get-CimInstance Win32_PnPEntity | Where-Object {
    $_.PNPClass -eq "Bluetooth" -or ($_.DeviceID -like "USB\VID_0BDA*" -or $_.DeviceID -like "USB\VID_13D3*" -or $_.DeviceID -like "USB\VID_8087*")
} | Select-Object Name, DeviceID, Status | Format-Table -AutoSize

Write-Host "`n[3] 磁盘与分区（检查 ESP 分区是否 >= 200MB）:" -ForegroundColor Yellow
Get-Disk | Select-Object Number, FriendlyName, PartitionStyle, @{N="SizeGB";E={[math]::Round($_.Size/1GB,1)}} | Format-Table -AutoSize
Get-Partition | Select-Object DiskNumber, PartitionNumber, DriveLetter, Type, @{N="SizeMB";E={[math]::Round($_.Size/1MB,1)}} | Format-Table -AutoSize

Write-Host "`n[4] Secure Boot 状态 (安装前必须在 BIOS 关闭):" -ForegroundColor Yellow
try {
    $sb = Confirm-SecureBootUEFI
    Write-Host "Secure Boot Enabled: $sb"
} catch {
    Write-Host "无法读取 SecureBoot 状态（请手动进 BIOS 确认已 Disabled）"
}

Write-Host "`n======================================================" -ForegroundColor Green
Write-Host "接下来请在 Windows 下完成以下 2 项本机专属文件生成：" -ForegroundColor Green
Write-Host "  1. 运行 SSDTTime (https://github.com/corpnewt/SSDTTime)" -ForegroundColor White
Write-Host "     -> 导出 DSDT 并生成 SSDT-EC.aml / SSDT-USBX.aml / SSDT-PLUG-ALT.aml / SSDT-CPUR.aml" -ForegroundColor White
Write-Host "     -> 复制到 EFI\OC\ACPI\ 并在 config.plist 中启用" -ForegroundColor White
Write-Host "  2. 运行 USBToolBox (https://github.com/USBToolBox/tool)" -ForegroundColor White
Write-Host "     -> 逐个插拔 U 盘识别所有 USB-A / USB-C 及内置摄像头/蓝牙端口" -ForegroundColor White
Write-Host "     -> 导出 UTBMap.kext 到 EFI\OC\Kexts\ 并在 config.plist 中启用" -ForegroundColor White
Write-Host "======================================================" -ForegroundColor Green
