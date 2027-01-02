"""Run with python3 tests/test_package.py. Never modify the developer's dist/."""
from pathlib import Path
import re
import json
import shutil
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
import zipfile

ROOT = Path(__file__).resolve().parents[1]


sys.path.insert(0, str(ROOT))
from scripts.package import validate, write_wowup_metadata


class PackageTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        for path in ROOT.iterdir():
            if path.is_file() and not path.name.startswith("."):
                shutil.copy(path, self.root)
        for name in ("scripts", "Locales", "tools/dev", "tools/RallyCallLab"):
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

    def test_wowup_metadata(self):
        manifest = write_wowup_metadata(self.package)
        self.assertEqual(manifest, self.package.with_name("release.json"))
        self.assertEqual(self.package.read_bytes(), self.original)
        entry, = json.loads(manifest.read_text())["releases"]
        self.assertEqual(entry["filename"], self.package.name)
        self.assertEqual(entry["version"], self.package.stem.replace("RallyCall-", "v"))
        self.assertFalse(entry["nolib"])
        interface = re.search(r"## Interface: (\d+)", (self.root / "RallyCall.toc").read_text())[1]
        self.assertEqual(entry["metadata"], [{"flavor": "forever", "interface": int(interface)}])

    def test_wowup_rejects_mismatched_name(self):
        wrong = self.package.rename(self.package.with_name("RallyCall-wrong.zip"))
        with self.assertRaises(ValueError):
            write_wowup_metadata(wrong)
        self.assertFalse(wrong.with_name("release.json").exists())

    def test_dev_is_separate(self):
        subprocess.run([sys.executable, "scripts/package.py", "--dev"], cwd=self.root,
                       check=True, capture_output=True)
        dev, = (self.root / "dist/dev").glob("*-dev.zip")
        validate(dev, dev=True)
        with self.assertRaises(ValueError):
            write_wowup_metadata(dev)
        with self.assertRaises(ValueError):
            validate(dev)
        self.assertEqual(self.original, self.package.read_bytes())
        with zipfile.ZipFile(dev) as archive:
            self.assertIn(b"-dev", archive.read("RallyCall/RallyCall.toc"))
            self.assertIn(b"apiPreview", archive.read("RallyCall/LocalePreview.lua"))

    def test_release_rejects_dev_settings(self):
        with (self.root / "Main.lua").open("a") as lua:
            lua.write("\nlocal override = RallyCallDB.devLocale\n")
        self.build(reject=True)

    def test_selected_runtime(self):
        with zipfile.ZipFile(self.package) as archive:
            ui = archive.read("RallyCall/SoaringUI.lua")
            config = json.loads((self.root / "SoaringUI.json").read_text())
            self.assertIn(f'SoaringUI {config["version"]} |'.encode(), ui)
            self.assertTrue({"Checkbox", "Sidebar"}.issubset(config["components"]))
            for name in config["components"]:
                self.assertIn(f"function DS.create{name}(".encode(), ui)
            for name in ("Table", "ListView", "Window", "Toast", "Drawer", "Tabs"):
                self.assertNotIn(f"function DS.create{name}(".encode(), ui)

    def test_runtime_drift(self):
        with (self.root / "SoaringUI.lua").open("a") as lua:
            lua.write("-- local change")
        self.build(reject=True)

    def test_manifest_drift(self):
        path = self.root / "SoaringUI.json"
        config = json.loads(path.read_text())
        config["components"].append("Table")
        path.write_text(json.dumps(config))
        self.build(reject=True)

    def test_runtime_only(self):
        with zipfile.ZipFile(self.package) as archive:
            self.assertTrue(all(n.startswith("RallyCall/") and (n.count("/") == 1 or n.startswith("RallyCall/Locales/"))
                                for n in archive.namelist()))
            self.assertEqual({n for n in archive.namelist() if n.endswith(".lua")},
                             {"RallyCall/" + n + ".lua" for n in
                              ("Locale", "Locales/enUS", "Locales/zhCN", "SoaringUI", "Model", "Client", "Reals", "Panel", "Recruit", "RaidRules", "Main")})

    def test_localization(self):
        with zipfile.ZipFile(self.package) as archive:
            tables = {}
            for name in archive.namelist():
                if not name.endswith(".lua"):
                    continue
                source = archive.read(name).decode()
                if "/Locales/" not in name:
                    self.assertNotRegex(source, r"[\u3400-\u9fff、，。]", name)
                    continue
                self.assertRegex(source, r"UPDATE_CONTENT\s*=\s*\{")
                if name.endswith("/enUS.lua"):
                    self.assertNotRegex(source, r"[\u3400-\u9fff、，。]")
                entries = re.findall(r'^\s*(\w+)\s*=\s*"(.*)",', source, re.M)
                self.assertEqual(len(entries), len(dict(entries)), name)
                tables[Path(name).stem] = dict(entries)
            en, zh = tables["enUS"], tables["zhCN"]
            self.assertEqual(en.keys(), zh.keys())
            toc = archive.read("RallyCall/RallyCall.toc").decode("utf-8-sig")
            version = re.search(r"^## Version: (.+)$", toc, re.MULTILINE)[1]
            for strings in (en, zh):
                self.assertEqual(strings["UPDATE_VERSION"], version)
                for key in ("NOTICE", "OK"):
                    self.assertTrue(strings["UPDATE_" + key].strip(), key)
                self.assertNotIn("UPDATE_FOOTER", strings)
                self.assertNotIn("COPY_LINK_HINT", strings)
            for key, value in en.items():
                fmt = r"%[.0-9]*[sdf%]"
                self.assertEqual(re.findall(fmt, value), re.findall(fmt, zh[key]), key)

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
