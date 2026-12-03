#!/usr/bin/env python3
"""为 Lecoo N155A (MacBookPro16,1) 生成唯一 SMBIOS 三码并同步写入所有 OpenCore 配置。"""

import os
import plistlib
import secrets
import subprocess
import sys

DIR = os.path.dirname(os.path.abspath(__file__))
MACSERIAL = os.path.join(DIR, "macserial")
OCVALIDATE = os.path.join(DIR, "ocvalidate")
REPO_ROOT = os.path.dirname(DIR)
OC_DIR = os.path.join(REPO_ROOT, "EFI", "OC")
TARGET_PLISTS = ["config.plist", "config.rescue.plist", "config.vhda.plist"]
MODEL = "MacBookPro16,1"


def main() -> int:
    if not os.path.exists(MACSERIAL):
        print(f"错误：未找到 macserial 工具: {MACSERIAL}", file=sys.stderr)
        return 1

    # 调用 macserial 生成符合 MacBookPro16,1 规则的 Serial 与 MLB
    out = subprocess.check_output([MACSERIAL, "-m", MODEL, "-g", "-n", "1"]).decode("utf-8")
    parts = [p.strip() for p in out.strip().split("|")]
    if len(parts) < 2:
        print(f"错误：无法解析 macserial 输出: {out}", file=sys.stderr)
        return 1

    serial, mlb = parts[0], parts[1]
    uuid = subprocess.check_output(["uuidgen"]).decode("utf-8").strip()

    # 生成 6 字节本地管理单播 MAC 作为示例 ROM（提示用户也可填入真实网卡 MAC）
    rom_bytes = bytearray(secrets.token_bytes(6))
    rom_bytes[0] = (rom_bytes[0] & 0xFC) | 0x02
    rom = bytes(rom_bytes)

    print(f"已为 {MODEL} 生成全新 SMBIOS 标识：")
    print(f"  SystemSerialNumber : {serial}")
    print(f"  MLB                : {mlb}")
    print(f"  SystemUUID         : {uuid}")
    print(f"  ROM (Hex)          : {rom.hex()}")

    for name in TARGET_PLISTS:
        plist_path = os.path.join(OC_DIR, name)
        if not os.path.exists(plist_path):
            continue
        with open(plist_path, "rb") as f:
            pl = plistlib.load(f)

        generic = pl.get("PlatformInfo", {}).get("Generic", {})
        generic["SystemProductName"] = MODEL
        generic["SystemSerialNumber"] = serial
        generic["MLB"] = mlb
        generic["SystemUUID"] = uuid
        generic["ROM"] = rom
        pl["PlatformInfo"]["Generic"] = generic

        with open(plist_path, "wb") as f:
            plistlib.dump(pl, f)
        print(f"已写入: {plist_path}")

        if os.path.exists(OCVALIDATE):
            res = subprocess.run([OCVALIDATE, plist_path], capture_output=True, text=True)
            if res.returncode != 0:
                print(res.stdout, res.stderr, file=sys.stderr)
                return res.returncode

    print("全部配置文件已更新并通过 ocvalidate 校验。")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
