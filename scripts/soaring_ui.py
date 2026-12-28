"""Materialize RallyCall's selected SoaringUI runtime beside the TOC."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / "SoaringUI.json"
LOCK = ROOT / "SoaringUI.lock"
RUNTIME = ROOT / "SoaringUI.lua"


def digest(data):
    return hashlib.sha256(data).hexdigest()


def verify(files):
    for name, expected in files.items():
        path = ROOT / name
        if not path.is_file() or digest(path.read_bytes()) != expected:
            raise ValueError(f"Unexpected {name}. Rebuild with python3 scripts/soaring_ui.py")


def prepare(source=None, pin=False):
    spec = json.loads(CONFIG.read_text())
    config_hash = digest(json.dumps(spec, sort_keys=True).encode())
    lock = {} if pin else json.loads(LOCK.read_text())
    if not pin:
        if config_hash != lock["config"]:
            raise ValueError("Unexpected SoaringUI.json changes. Review before pinning.")
        if source is None and RUNTIME.exists():
            verify(lock["files"])
            return
    if source is None:
        source = Path(os.environ.get("SOARINGUI_ROOT", ROOT.parent / "SoaringUI"))
    if not (source / "scripts/build.py").is_file():
        raise SystemExit("Set SOARINGUI_ROOT to a SoaringUI checkout at " + lock.get("revision", spec["version"]))
    with tempfile.TemporaryDirectory() as tmp:
        archive = Path(tmp) / "runtime.zip"
        subprocess.run([sys.executable, str(source / "scripts/build.py"), "--config", str(CONFIG),
                        "--output", str(archive)], check=True)
        with zipfile.ZipFile(archive) as z:
            lua = z.read("SoaringUI/SoaringUI.lua")
            hashes = {Path(n).name: digest(z.read(n)) for n in z.namelist()}
        if not pin and hashes != lock["files"]:
            raise ValueError("Unexpected SoaringUI build. Check out " + lock["revision"])
        verify({k: v for k, v in hashes.items() if k != RUNTIME.name})
        if pin:
            revision = subprocess.check_output(["git", "-C", str(source), "rev-parse", "HEAD"], text=True).strip()
            lock = dict(version=spec["version"], revision=revision, config=config_hash, files=hashes)
            LOCK.write_text(json.dumps(lock, indent=2) + "\n")
        RUNTIME.write_bytes(lua)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="SoaringUI checkout")
    parser.add_argument("--pin", action="store_true", help="Accept a reviewed dependency update")
    args = parser.parse_args()
    prepare(args.source, args.pin)
