# GitHub Releases

Before drafting, publishing, or editing a RallyCall GitHub Release, read
[the release guide](docs/releases/README.md) and [the Markdown template](docs/releases/template.md).
Use `python3 scripts/release_notes.py docs/releases/vX.Y.Z.json` with the actual version.
Use an English-only title. Separate English and Chinese notes with a horizontal rule.
Use change categories as headings and omit language labels. Review both generated languages and use the generated title and body for GitHub.
Keep historical notes accurate to their tag. Verify the published text, tag, and ZIP after any update.
Generating notes does not publish a release.
