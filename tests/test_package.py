"""Run with python3 tests/test_package.py. Never modify the developer's dist/."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]


sys.path.insert(0, str(ROOT))
from scripts.package import validate


class PackageTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        for path in ROOT.iterdir():
            if path.is_file() and not path.name.startswith("."):
                shutil.copy(path, self.root)
        for name in ("scripts", "tools/RallyCallLab"):
            shutil.copytree(ROOT / name, self.root / name,
                            ignore=shutil.ignore_patterns("*.ttf", "reports", "__pycache__"))
        self.build()
        self.package, = (self.root / "dist").glob("*.zip")
        self.original = self.package.read_bytes()

    def build(self, reject=False):
        result = subprocess.run([sys.executable, "-O", "scripts/package.py"],
                                cwd=self.root, capture_output=True, text=True)
        if reject:
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("Unexpected", result.stderr)
            self.assertEqual(self.package.read_bytes(), self.original)
        else:
            self.assertEqual(result.returncode, 0, result.stderr)

    def test_runtime_only(self):
        with zipfile.ZipFile(self.package) as archive:
            self.assertTrue(all(n.startswith("RallyCall/") and n.count("/") == 1
                                for n in archive.namelist()))
            self.assertEqual({n for n in archive.namelist() if n.endswith(".lua")},
                             {"RallyCall/" + n + ".lua" for n in
                              ("DesignSystem", "Model", "Client", "Panel", "Recruit", "Main")})

    def test_main_window_binding(self):
        with zipfile.ZipFile(self.package) as archive:
            bindings = ET.fromstring(archive.read("RallyCall/Bindings.xml"))
        toggle = bindings.find("Binding[@name='RALLYCALL_TOGGLE']")
        self.assertIsNotNone(toggle)
        self.assertEqual(toggle.get("category"), "BINDING_HEADER_RALLYCALL")
        self.assertEqual(toggle.text.strip(), "RallyCall_Toggle()")

    def test_probe_in_archive(self):
        with zipfile.ZipFile(self.package, "a") as archive:
            archive.write(self.root / "tools/RallyCallLab/Panel.lua", "RallyCall/tools/RallyCallLab/Panel.lua")
        with self.assertRaisesRegex(ValueError, "Unexpected files"):
            validate(self.package)

    def test_probe_added_to_manifest(self):
        shutil.copy(self.root / "tools/RallyCallLab/Lab.lua", self.root)
        with (self.root / "RallyCall.toc").open("a") as toc:
            toc.write("\nLab.lua\n")
        self.build(reject=True)

    def test_probe_command_in_runtime(self):
        with (self.root / "Main.lua").open("a") as lua:
            lua.write('\nSLASH_RALLYCALLLAB1 = "/rclab"\n')
        self.build(reject=True)


if __name__ == "__main__":
    unittest.main()
