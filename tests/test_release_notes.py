"""Run with python3 tests/test_release_notes.py."""
import json
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from scripts.release_notes import render, write_notes


class ReleaseNotesTests(unittest.TestCase):
    def setUp(self):
        self.notes = json.loads((ROOT / "docs/releases/v0.1.3.json").read_text(encoding="utf-8"))

    def test_bilingual_release(self):
        self.notes["version"] = "1.2.3"
        title, body = render(self.notes)
        self.assertEqual(title, "RallyCall v1.2.3 — " + self.notes["title"])
        self.assertNotIn("## English", body)
        self.assertNotIn("## 简体中文", body)
        sections = body.split("\n---\n")
        self.assertEqual(len(sections), 2)
        for i, section in enumerate(sections):
            headings = [["New", "Improved", "Fixed"], ["新增", "改进", "修复"]]
            self.assertEqual([line[4:] for line in section.splitlines() if line.startswith("### ")],
                             headings[i])
            self.assertIn(self.notes["support"][i], section)
            self.assertIn("/download/v1.2.3/RallyCall-1.2.3.zip", section)
            self.assertEqual([line[2:] for line in section.splitlines() if line.startswith("- ")],
                             [row[i] for group in self.notes["changes"].values() for row in group])

    def test_channel_names(self):
        self.notes["version"] = "1.12.3"
        with tempfile.TemporaryDirectory() as tmp:
            _, out = write_notes(self.notes, Path(tmp))
            self.assertEqual((out / "curseforge-display-name.txt").read_text(), "v1.12.3\n")
            self.assertEqual((out / "github-title.txt").read_text(encoding="utf-8"),
                             "RallyCall v1.12.3 — " + self.notes["title"] + "\n")

    def test_one_category(self):
        self.notes["changes"] = {"fixed": [["Resolved.", "已修复。"]]}
        _, body = render(self.notes)
        self.assertEqual(body.count("### "), 2)
        self.assertTrue(body.startswith("### Fixed"))
        self.assertIn("### 修复", body)

    def test_reject_incomplete_release(self):
        for key, value in [("version", "../other"), ("title", ["English only"]),
                           ("support", ["WoW", " "]), ("changes", []),
                           ("title", "Fix / 修复"), ("changes", {"new": []}),
                           ("changes", {"other": []}), ("changes", {"fixed": [["One", ""]]})]:
            with self.subTest(key=key), self.assertRaises(ValueError):
                render({**self.notes, key: value})


if __name__ == "__main__":
    unittest.main()
