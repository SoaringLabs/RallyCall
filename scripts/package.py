"""Build only the addon runtime. Validate the ZIP before publishing it."""
import argparse
import json
import re
from pathlib import Path
import tempfile
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]
MODULES = ("Locales/enUS.lua", "Locales/zhCN.lua", "Locale.lua",
    "SoaringUI.lua", "Model.lua", "Client.lua", "Reals.lua", "Panel.lua", "Recruit.lua", "RaidRules.lua", "Main.lua")
FILES = (
    "RallyCall.toc", "Bindings.xml", "Refresh.tga", "RallyCall.tga", "LICENSE",
    "RallyPlate.tga", "RallyValley.blp", "RallyHorn.tga", "RaidLock.tga", "UsersThree.tga",
    "User.tga", "GearSix.tga", "XRegular.tga", "PlusRegular.tga", "CaretDownBold.tga",
    "XBold.tga", "CheckBold.tga", "MapPinBold.tga", "ProhibitBold.tga", "CircleBold.tga",
    "StarBold.tga", "AppWindowBold.tga", "InfoBold.tga", "MagnifyingGlassBold.tga",
    "ListBulletsBold.tga", "CopyBold.tga",
    "Phosphor-LICENSE.txt",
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


def write_wowup_metadata(path):
    """Describe a validated Forever ZIP without rebuilding or modifying it."""
    validate(path)
    with zipfile.ZipFile(path) as archive:
        toc = archive.read("RallyCall/RallyCall.toc").decode("utf-8-sig")
    fields = dict(re.findall(r"^## (\w+):[ \t]*(.+)$", toc, re.MULTILINE))
    version = fields["Version"].strip()
    interface = fields["Interface"].strip()
    if not re.fullmatch(r"\d+\.\d+\.\d+", version) or path.name != f"RallyCall-{version}.zip":
        raise ValueError("Expected a release ZIP matching the TOC version")
    if fields.get("AllowLoadGameType", "").strip() != "camelot" or not re.fullmatch(r"16\d{3}", interface):
        raise ValueError("Expected a WoW Forever TOC")
    release = {
        "name": f"RallyCall v{version}",
        "version": f"v{version}",
        "filename": path.name,
        "nolib": False,
        "metadata": [{"flavor": "forever", "interface": int(interface)}],
    }
    out = path.with_name("release.json")
    out.write_text(json.dumps({"releases": [release]}, indent=2) + "\n", encoding="utf-8")
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--dev", action="store_true", help="Include the language preview in dist/dev/")
    mode.add_argument("--wowup", type=Path, metavar="ZIP",
                      help="Write release.json alongside a tested release ZIP without rebuilding")
    args = parser.parse_args()
    if args.wowup:
        print(write_wowup_metadata(args.wowup))
        return
    from soaring_ui import prepare
    prepare()
    dev = args.dev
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
