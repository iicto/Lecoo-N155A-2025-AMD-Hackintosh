"""2026-12-16. Offline checks for the N155A ACPI fragments. No writes."""

import argparse
import hashlib
import plistlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent
REFERENCE = "b4426005b3d5691ce2386d7170c49ccacd20cf69678de57779c2838a31538225"


def check(table, sleep):
    if (len(table) < 36 or table[:4] != b"DSDT"
            or int.from_bytes(table[4:8], "little") != len(table)
            or sum(table) % 256):
        raise ValueError("Invalid DSDT header, length or checksum")
    if hashlib.sha256(table).hexdigest() != REFERENCE:
        raise ValueError("Different firmware table. Review the AML and EC layout manually.")
    used = set()
    for group in (["battery", "sleep"] if sleep else ["battery"]):
        fragment = plistlib.loads((ROOT / (group + ".fragment.plist")).read_bytes())
        for patch in fragment["ACPI"]["Patch"]:
            src, dst = patch["Find"], patch["Replace"]
            if not (patch["Enabled"] and patch["Count"] == 1
                    and patch["TableSignature"] == table[:4]
                    and patch["TableLength"] == len(table)
                    and patch["OemTableId"] == table[16:24]
                    and not any(patch[k] for k in
                                ("Mask", "ReplaceMask", "Base", "BaseSkip", "Skip", "Limit"))
                    and src and len(src) == len(dst)
                    and table.count(src) == 1 and dst not in table):
                raise ValueError("Unsafe match: " + patch["Comment"])
            pos = table.index(src)
            span = range(pos, pos + len(src))
            if used.intersection(span):
                raise ValueError("Overlapping patches")
            used.update(span)
            print(f'{group} 0x{pos:x} {patch["Comment"]}')
    print("Exact reference table and unique matches. No files modified.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dsdt", type=Path, help="Unmodified binary DSDT.aml")
    parser.add_argument("--sleep", action="store_true", help="Also check S4 and lid patches")
    args = parser.parse_args()
    try:
        check(args.dsdt.read_bytes(), args.sleep)
    except (ValueError, OSError, KeyError, plistlib.InvalidFileException) as exc:
        parser.error(str(exc))
