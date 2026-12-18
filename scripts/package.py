"""Build only the addon runtime. Validate the ZIP before publishing it."""
from pathlib import Path
import tempfile
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]
MODULES = ("DesignSystem.lua", "Model.lua", "Client.lua", "Panel.lua", "Recruit.lua", "Main.lua")
FILES = (
    "RallyCall.toc", "Bindings.xml", "Refresh.tga", "RallyCall.tga", "LICENSE",
    "RallyPlate.tga", "RallyValley.blp", "RallyHorn.tga", "UsersThree.tga",
    "User.tga", "GearSix.tga", "XRegular.tga", "PlusRegular.tga", "Phosphor-LICENSE.txt",
    *MODULES,
)
PROBE_MARKERS = (b"rallycalllab", b"/rclab", b"/rallytest", b"/rc17fix", b"/rc17sample")


def validate(path):
    with zipfile.ZipFile(path) as archive:
        if archive.namelist() != [f"RallyCall/{name}" for name in FILES]:
            raise ValueError("Unexpected files in RallyCall ZIP")
        if archive.testzip() is not None:
            raise ValueError("Corrupt RallyCall ZIP")
        for name in archive.namelist():
            if name.endswith((".lua", ".toc", ".xml")):
                content = archive.read(name).lower()
                if any(marker in content for marker in PROBE_MARKERS):
                    raise ValueError(f"Unexpected test probe reference in {name}")


def main():
    lines = (ROOT / "RallyCall.toc").read_text(encoding="utf-8-sig").splitlines()
    version = next(line.split(": ", 1)[1] for line in lines if line.startswith("## Version: "))
    entries = tuple(line.strip() for line in lines if line.strip() and not line.lstrip().startswith("#"))
    if entries != MODULES:
        raise ValueError("Unexpected RallyCall.toc entries. Check the runtime module list and load order.")
    ET.parse(ROOT / "Bindings.xml")
    out = ROOT / "dist" / f"RallyCall-{version}.zip"
    out.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=out.parent) as temp:
        candidate = Path(temp) / out.name
        with zipfile.ZipFile(candidate, "w", zipfile.ZIP_DEFLATED) as archive:
            for name in FILES:
                archive.write(ROOT / name, f"RallyCall/{name}")
        validate(candidate)
        candidate.replace(out)
    print(out)


if __name__ == "__main__":
    main()
