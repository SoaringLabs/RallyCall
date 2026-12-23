"""Run with python3 tests/test_release_notes.py."""
import json
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from scripts.release_notes import render


class ReleaseNotesTests(unittest.TestCase):
    def setUp(self):
        self.notes = json.loads((ROOT / "docs/releases/v0.1.3.json").read_text(encoding="utf-8"))

    def test_bilingual_release(self):
        self.notes["version"] = "1.2.3"
        title, body = render(self.notes)
        self.assertEqual(title, "RallyCall v1.2.3 — " + " / ".join(self.notes["title"]))
        self.assertTrue(body.startswith("## English\n"))
        sections = body.split("## 简体中文\n")
        self.assertEqual(len(sections), 2)
        for i, section in enumerate(sections):
            self.assertIn(self.notes["support"][i], section)
            self.assertIn("/download/v1.2.3/RallyCall-1.2.3.zip", section)
            self.assertEqual([line[2:] for line in section.splitlines() if line.startswith("- ")],
                             [row[i] for row in self.notes["changes"]])

    def test_reject_incomplete_release(self):
        for key, value in [("version", "../other"), ("title", ["English only"]),
                           ("support", ["WoW", " "]), ("changes", []),
                           ("changes", [["One", ""]])]:
            with self.subTest(key=key), self.assertRaises(ValueError):
                render({**self.notes, key: value})


if __name__ == "__main__":
    unittest.main()
