"""Build only the addon runtime. No docs, secrets, or SavedVariables."""
from pathlib import Path
import zipfile
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
toc = root / "RallyCall.toc"
lines = toc.read_text().splitlines()
version = next(line.split(": ", 1)[1] for line in lines if line.startswith("## Version: "))
files = [toc, root / "Bindings.xml", root / "Refresh.tga", root / "RallyCall.tga", root / "LICENSE"]
files.extend(root / name for name in ("RallyPlate.tga", "RallyValley.blp", "RallyHorn.tga", "UsersThree.tga", "User.tga", "GearSix.tga", "XRegular.tga", "PlusRegular.tga", "Phosphor-LICENSE.txt"))
ET.parse(files[1])
for line in lines:
    if line.endswith(".lua"):
        assert Path(line).name == line
        files.append(root / line)
out = root / "dist" / f"RallyCall-{version}.zip"
out.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as archive:
    for file in files:
        archive.write(file, f"RallyCall/{file.name}")
with zipfile.ZipFile(out) as archive:
    assert archive.testzip() is None
    assert len(archive.namelist()) == len(files)
print(out)
