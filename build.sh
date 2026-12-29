#!/usr/bin/env python3
"""Build flashable Magisk module zip archives into dist/."""

import os
import sys
import zipfile

ROOT = os.path.dirname(os.path.abspath(__file__))
DIST = os.path.join(ROOT, "dist")

MODULES = {
    "teyes_gpu_perf": [
        "module.prop",
        "customize.sh",
        "service.sh",
        "uninstall.sh",
    ],
    "teyes_remote_access": [
        "module.prop",
        "customize.sh",
        "service.sh",
        "uninstall.sh",
        "adbd_tcp.sh",
        "wg_watchdog.sh",
    ],
    "teyes_agps_opt": [
        "module.prop",
        "customize.sh",
        "post-fs-data.sh",
        "service.sh",
        "uninstall.sh",
        "system/vendor/etc/supl.xml",
        "system/etc/gps_debug.conf",
    ],
}


def read_version(mod_dir: str) -> str:
    prop_path = os.path.join(mod_dir, "module.prop")
    with open(prop_path, "r", encoding="utf-8") as f:
        for line in f:
            if line.startswith("version="):
                return line.split("=", 1)[1].strip()
    return "0.0"


def build_module(name: str, files: list[str]) -> str:
    mod_dir = os.path.join(ROOT, name)
    version = read_version(mod_dir)
    os.makedirs(DIST, exist_ok=True)
    out_zip = os.path.join(DIST, f"{name}-v{version}.zip")

    with zipfile.ZipFile(out_zip, "w", zipfile.ZIP_DEFLATED) as zf:
        for rel in files:
            path = os.path.join(mod_dir, rel)
            info = zipfile.ZipInfo(rel)
            info.external_attr = (0o100755 if rel.endswith(".sh") else 0o100644) << 16
            with open(path, "rb") as f:
                data = f.read().replace(b"\r\n", b"\n")
            zf.writestr(info, data)

    print(f"Built {out_zip} ({os.path.getsize(out_zip)} bytes)")
    return out_zip


def main() -> int:
    targets = sys.argv[1:] or list(MODULES.keys())
    for name in targets:
        if name not in MODULES:
            print(f"Unknown module: {name}", file=sys.stderr)
            return 1
        build_module(name, MODULES[name])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
