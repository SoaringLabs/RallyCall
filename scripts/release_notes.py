"""Render a GitHub release title and bilingual Markdown body without publishing."""
import argparse
import json
from pathlib import Path
import re
from string import Template

ROOT = Path(__file__).resolve().parents[1]


def render(notes):
    version = notes["version"]
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version):
        raise ValueError("Expected a version such as 0.1.3")

    def pair(values):
        if not isinstance(values, list) or len(values) != 2 or not all(
            isinstance(v, str) and v.strip() and len(v.splitlines()) == 1 for v in values
        ):
            raise ValueError("Each entry needs one English and one Chinese line")
        return [v.strip() for v in values]

    changes = [pair(row) for row in notes["changes"]]
    if not changes:
        raise ValueError("Include at least one player-facing change")
    fields = {"version": version}
    for i, lang in enumerate(("en", "zh")):
        fields["title_" + lang] = pair(notes["title"])[i]
        fields["support_" + lang] = pair(notes["support"])[i]
        fields["changes_" + lang] = "\n".join("- " + row[i] for row in changes)
    template = (ROOT / "docs/releases/template.md").read_text(encoding="utf-8")
    title, body = Template(template).substitute(fields).split("\n\n", 1)
    return title, body


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("notes", type=Path)
    args = parser.parse_args()
    data = json.loads(args.notes.read_text(encoding="utf-8"))
    title, body = render(data)
    out = ROOT / "dist" / ("v" + data["version"])
    out.mkdir(parents=True, exist_ok=True)
    (out / "github-title.txt").write_text(title + "\n", encoding="utf-8")
    (out / "github-body.md").write_text(body, encoding="utf-8")
    print(title, out / "github-body.md", sep="\n")
