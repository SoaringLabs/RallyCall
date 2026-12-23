# Release notes

Read [the template](template.md) before preparing a release. Its first line is the GitHub title.
The rest is the body, with English first and Simplified Chinese second. Both sections include
the same changes, compatibility information, and a direct link to the versioned addon ZIP.

## Prepare the notes

1. Review the changes since the previous release. Copy [v0.1.3.json](v0.1.3.json) to
   `docs/releases/vX.Y.Z.json` and replace the example content. Set `version` without the leading `v`.
2. Set `title` to a single English feature summary. The template adds the product name and version.
   Group `changes` by `new` (New / 新增), `improved` (Improved / 改进), and `fixed` (Fixed / 修复).
   Omit unused categories. Each entry is an English and Simplified Chinese pair, in that order.
   Start new features with a short bold label and use the actual button names from that version.
   The two languages are separated by a horizontal rule. Use only category headings, never language headings.
3. Update `support` for this release. Distinguish UI language support from regions tested in game.
   Include upgrade steps or known limitations when they affect players.
4. Run the generator from the repository root, replacing the example version as needed.

```sh
python3 scripts/release_notes.py docs/releases/v0.1.3.json
```

The generator reads `template.md` on every run. It writes `github-title.txt`, `github-body.md`, and `curseforge-display-name.txt`
to `dist/vX.Y.Z/`. Review the rendered Markdown in both languages. Edit the JSON and regenerate
to correct the wording. Commit the source JSON with the release changes.

## Publish and verify

- Match the JSON version to the release tag, the tagged `RallyCall.toc`, and the tested
  `RallyCall-X.Y.Z.zip`. For a new release, update the download and release links in both READMEs.
- Use the generated title and body for the GitHub Release. Attach the tested release ZIP.
  When editing historical notes, keep the original tag, assets, and publication status.
- Read the published release back and compare both languages, title, tag, and asset name.
  Check that the download links point to that release. Verify the latest stable release separately.

### CurseForge

1. Open [RallyCall Files](https://authors.curseforge.com/#/projects/1896246/files) and match the version to the tested ZIP.
2. Set the file **Display Name** to the single line from `curseforge-display-name.txt`, for example
   `v0.1.3`. Keep the project name and the ZIP filename (`RallyCall-0.1.3.zip`) unchanged.
   The longer feature title belongs on GitHub. Put the bilingual changes in **Changelog**.
3. After saving, check the Files list for the exact version label, filename, game version and review status.
   Record public availability separately from submission for review.
