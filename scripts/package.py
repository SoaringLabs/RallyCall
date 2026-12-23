"""Build only the addon runtime. Validate the ZIP before publishing it."""
import argparse
from pathlib import Path
import tempfile
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]
MODULES = ("Locales/enUS.lua", "Locales/zhCN.lua", "Locale.lua",
    "DesignSystem.lua", "Model.lua", "Client.lua", "Panel.lua", "Recruit.lua", "Main.lua")
FILES = (
    "RallyCall.toc", "Bindings.xml", "Refresh.tga", "RallyCall.tga", "LICENSE",
    "RallyPlate.tga", "RallyValley.blp", "RallyHorn.tga", "UsersThree.tga",
    "User.tga", "GearSix.tga", "XRegular.tga", "PlusRegular.tga", "Phosphor-LICENSE.txt",
    *MODULES,
)
PROBE_MARKERS = (b"rallycalllab", b"/rclab", b"/rallytest", b"/rc17fix", b"/rc17sample")


DEV_MODULE = "LocalePreview.lua"
DEV_MARKERS = (b"devlocale", b"apipreview", b"localepreview", b"preview_class_", b"previewnames")


def validate(path, *, dev=False):
    files = FILES + ((DEV_MODULE,) if dev else ())
    with zipfile.ZipFile(path) as archive:
        if archive.namelist() != [f"RallyCall/{name}" for name in files]:
            raise ValueError("Unexpected files in RallyCall ZIP")
        if archive.testzip() is not None:
            raise ValueError("Corrupt RallyCall ZIP")
        toc = archive.read("RallyCall/RallyCall.toc").decode("utf-8-sig").splitlines()
        expected = list(MODULES)
        if dev:
            expected.insert(expected.index("Locale.lua") + 1, DEV_MODULE)
        if [s.strip() for s in toc if s.strip() and not s.lstrip().startswith("#")] != expected:
            raise ValueError("Unexpected runtime modules or load order")
        for name in archive.namelist():
            if name.endswith((".lua", ".toc", ".xml")):
                content = archive.read(name).lower()
                if not dev and any(marker in content for marker in DEV_MARKERS):
                    raise ValueError(f"Unexpected development code in {name}")
                if any(marker in content for marker in PROBE_MARKERS):
                    raise ValueError(f"Unexpected test probe reference in {name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--dev", action="store_true", help="Include the language preview in dist/dev/")
    dev = parser.parse_args().dev
    lines = (ROOT / "RallyCall.toc").read_text(encoding="utf-8-sig").splitlines()
    version = next(line.split(": ", 1)[1] for line in lines if line.startswith("## Version: "))
    entries = tuple(line.strip() for line in lines if line.strip() and not line.lstrip().startswith("#"))
    if entries != MODULES:
        raise ValueError("Unexpected RallyCall.toc entries. Check the runtime module list and load order.")
    ET.parse(ROOT / "Bindings.xml")
    build = version + "-dev" if dev else version
    directory = ROOT / "dist"
    if dev:
        directory /= "dev"
        lines[lines.index("## Version: " + version)] = "## Version: " + build
        lines.insert(lines.index("Locale.lua") + 1, DEV_MODULE)
    out = directory / f"RallyCall-{build}.zip"
    out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=out.parent) as temp:
        candidate = Path(temp) / out.name
        with zipfile.ZipFile(candidate, "w", zipfile.ZIP_DEFLATED) as archive:
            for name in FILES:
                if dev and name == "RallyCall.toc":
                    archive.writestr("RallyCall/RallyCall.toc", "\n".join(lines) + "\n")
                else:
                    archive.write(ROOT / name, f"RallyCall/{name}")
            if dev:
                archive.write(ROOT / "tools/dev" / DEV_MODULE, f"RallyCall/{DEV_MODULE}")
        validate(candidate, dev=dev)
        candidate.replace(out)
    print(out)


if __name__ == "__main__":
    main()
