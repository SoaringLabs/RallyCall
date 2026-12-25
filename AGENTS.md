# Releases

Before drafting, publishing, or editing a RallyCall release on GitHub, 新手盒子 (NewBeeBox), or CurseForge, read
[the release guide](docs/releases/README.md) and [the Markdown template](docs/releases/template.md).
Use `python3 scripts/release_notes.py docs/releases/vX.Y.Z.json` with the actual version.
For GitHub, use an English-only title. Separate English and Chinese notes with a horizontal rule.
Use change categories as headings and omit language labels. Review both generated languages and use the generated title and body for GitHub.
Keep historical notes accurate to their tag. Verify the published text, tag, and ZIP after any update.
Generating notes does not publish a release.

For every stable release, publish the same tested ZIP to GitHub, 新手盒子 and CurseForge.
Follow the channel checklist in the release guide. Record each submission, moderation
status and public download separately. Resume only unfinished channels.

For CurseForge project 1896246, use the generated `curseforge-display-name.txt` for the
file Display Name (only `vX.Y.Z`). Keep feature descriptions in the bilingual changelog.
Verify the saved display name, ZIP filename, and moderation status in Files.

For WowUp, follow the release guide to generate `release.json` from the tested ZIP with
`python3 scripts/package.py --wowup <ZIP>`. Include it alongside the ZIP on GitHub.
Verify repository URL installation and WowUp Hub search separately.
