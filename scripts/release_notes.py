"""Generate GitHub release notes and the CurseForge file display name without publishing."""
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

    title = notes["title"]
    if (not isinstance(title, str) or not re.search("[a-zA-Z]", title)
            or re.search(r"[\u3400-\u9fff\r\n]", title)):
        raise ValueError("Use a single English title")

    headings = {"new": ("New", "新增"), "improved": ("Improved", "改进"), "fixed": ("Fixed", "修复")}
    changes = notes["changes"]
    if not isinstance(changes, dict) or not changes or changes.keys() - headings.keys():
        raise ValueError("Group changes under new, improved or fixed")
    sections = [[], []]
    for key, labels in headings.items():
        if key not in changes:
            continue
        if not isinstance(changes[key], list) or not changes[key]:
            raise ValueError(f"Remove empty category: {key}")
        rows = [pair(row) for row in changes[key]]
        for i, label in enumerate(labels):
            bullets = "\n".join("- " + row[i] for row in rows)
            sections[i].append(f"### {label}\n\n{bullets}")

    fields = {"version": version, "title": title.strip()}
    for i, support in enumerate(pair(notes["support"])):
        lang = ("en", "zh")[i]
        fields["support_" + lang] = support
        fields["changes_" + lang] = "\n\n".join(sections[i])
    template = (ROOT / "docs/releases/template.md").read_text(encoding="utf-8")
    title, body = Template(template).substitute(fields).split("\n\n", 1)
    return title, body


def write_notes(data, directory):
    title, body = render(data)
    tag = "v" + data["version"]
    out = directory / tag
    out.mkdir(parents=True, exist_ok=True)
    (out / "github-title.txt").write_text(title + "\n", encoding="utf-8")
    (out / "github-body.md").write_text(body, encoding="utf-8")
    (out / "curseforge-display-name.txt").write_text(tag + "\n", encoding="utf-8")
    return title, out


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("notes", type=Path)
    args = parser.parse_args()
    data = json.loads(args.notes.read_text(encoding="utf-8"))
    title, out = write_notes(data, ROOT / "dist")
    print(title, out / "github-body.md", out / "curseforge-display-name.txt", sep="\n")
