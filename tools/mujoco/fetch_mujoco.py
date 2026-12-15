#!/usr/bin/env python3
"""Download the official prebuilt MuJoCo release (Apache 2.0) for the Stickframe GDExtension.

    python tools/mujoco/fetch_mujoco.py [linux|windows ...]

Puts headers and import libraries in native/mujoco/<platform>/ (ignored by git) and the shared
library next to the extension in addons/stickframe/editor/mujoco/bin/. Archives are checked
against pinned SHA-256 sums. Issue #56.
"""
import hashlib
import io
import shutil
import sys
import tarfile
import urllib.request
import zipfile
from pathlib import Path

VERSION = "4.1.0"
URL = "https://github.com/google-deepmind/mujoco/releases/download/{v}/{name}"
ARCHIVES = {
    "linux": ("mujoco-{v}-linux-x86_64.tar.gz",
              "37ccefc17bbd880239337c1a51622140b19287769130acb619ceccf921eae8a7"),
    "windows": ("mujoco-{v}-windows-x86_64.zip",
                "1c5c6ec5da048e242082ea794e92fc52fe4bb0e90f4cf474407b233edc52e748"),
}
ROOT = Path(__file__).resolve().parents[2]
BIN = ROOT / "addons" / "stickframe" / "editor" / "mujoco" / "bin"


def fetch(platform: str) -> None:
    name, sha = ARCHIVES[platform]
    name = name.format(v=VERSION)
    print(f"downloading {name}")
    blob = urllib.request.urlopen(URL.format(v=VERSION, name=name)).read()
    digest = hashlib.sha256(blob).hexdigest()
    if digest != sha:
        sys.exit(f"checksum mismatch for {name}: {digest}")
    dest = ROOT / "native" / "mujoco" / platform
    shutil.rmtree(dest, ignore_errors=True)
    dest.mkdir(parents=True)
    BIN.mkdir(parents=True, exist_ok=True)
    if platform == "linux":
        with tarfile.open(fileobj=io.BytesIO(blob)) as tar:
            tar.extractall(dest, filter="data")
        top = dest / f"mujoco-{VERSION}"
        for sub in ("include", "lib"):
            shutil.move(str(top / sub), str(dest / sub))
        shutil.copy2(top / "LICENSE", dest / "LICENSE")
        shutil.rmtree(top)
        real = dest / "lib" / f"libmujoco.so.{VERSION}"
        shutil.copy2(real, BIN / f"libmujoco.so.{VERSION}")
    else:
        with zipfile.ZipFile(io.BytesIO(blob)) as zf:
            for info in zf.infolist():
                path = info.filename.replace("\\", "/")
                if not path.startswith(("include/", "lib/", "bin/mujoco.dll", "LICENSE")) or path.endswith("/"):
                    continue
                out = dest / path
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_bytes(zf.read(info))
        shutil.copy2(dest / "bin" / "mujoco.dll", BIN / "mujoco.dll")
    shutil.copy2(dest / "LICENSE", BIN / "MUJOCO_LICENSE")
    print(f"ok: {dest} and {BIN}")


if __name__ == "__main__":
    for p in sys.argv[1:] or ["linux", "windows"]:
        fetch(p)
