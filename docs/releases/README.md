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
4. Update `UPDATE_CONTENT` in both [English](../../Locales/enUS.lua) and
   [Simplified Chinese](../../Locales/zhCN.lua) using the same fields and list order.
   The dialog displays the TOC version. Set `UPDATE_VERSION` to match it in each locale
   so stale announcements stay hidden. See [in-game notices](#in-game-notices).
5. Run the generator from the repository root, replacing the example version as needed.

```sh
python3 scripts/release_notes.py docs/releases/v0.1.3.json
```

The generator reads `template.md` on every run. It writes `github-title.txt`, `github-body.md`, and `curseforge-display-name.txt`
to `dist/vX.Y.Z/`. Review the rendered Markdown in both languages. Edit the JSON and regenerate
to correct the wording. Commit the source JSON with the release changes.

## Publish and verify

Every stable release targets **GitHub Releases, 新手盒子 (NewBeeBox) and CurseForge**.
Build once with `python3 scripts/package.py`. Record the commit, filename and SHA-256
of the tested ZIP. Use that same file for all three channels. WowUp uses the GitHub assets.

| Channel | Upload | Verify |
| --- | --- | --- |
| GitHub | ZIP and WowUp manifest | Tag, bilingual notes, latest stable and downloaded ZIP digest |
| 新手盒子 | ZIP and Chinese changes | Version, game edition, submission status and public download |
| CurseForge | ZIP and bilingual changes | Display name, filename, game version, review status and public download |

Record the URL or file ID and observed status for each channel in the release task.
Check existing files before retrying. If a submission is pending review, keep its public
availability pending and recheck after approval. Avoid uploading a duplicate.

### GitHub

- Match the JSON version to the release tag, the tagged `RallyCall.toc`, and the tested
  `RallyCall-X.Y.Z.zip`. For a new release, update the download and release links in both READMEs.
- Use the generated title and body for the GitHub Release. Attach the tested release ZIP.
  For a new stable release, open the compare link from **Prepare landing release** in Actions.
  Follow the [landing sync guide](../../landing/README.md#release-sync-and-availability) and check the version, ZIP name,
  and links in both languages. Update each channel only after verifying its own status.
  When editing historical notes, keep the original tag, assets, and publication status.
- Read the published release back and compare both languages, title, tag, and asset name.
  Check that the download links point to that release. Verify the latest stable release separately.

### 新手盒子 (NewBeeBox)

1. In 创作者中心 → 内容管理, find [集结号 (RallyCall)](https://www.wclbox.com/games/1/PluginItem/47738?version=9)
   and choose **发布新版**. Preserve the listing description and screenshots.
2. Upload the tested ZIP. Use the packaged TOC version without the `v` prefix.
   Select the matching 无限 client version (for example, 1.60.1 for interface 16001).
   Paste the Chinese changes from the generated body into **更新日志**.
3. Choose **提交发布**. Check the dashboard status, then verify the version and
   game compatibility on the public listing separately.

### CurseForge

1. Open [RallyCall Files](https://authors.curseforge.com/#/projects/1896246/files) and match the version to the tested ZIP.
2. Set the file **Display Name** to the single line from `curseforge-display-name.txt`, for example
   `v0.1.3`. Keep the project name and the ZIP filename (`RallyCall-0.1.3.zip`) unchanged.
   The longer feature title belongs on GitHub. Put the bilingual changes in **Changelog**.
3. For a stable build, select Release and the matching WoW Forever game version.
   Check the publication setting so an approved file is published as intended.
4. After saving, check the Files list for the exact version label, filename, game version and review status.
   Record public availability separately from submission for review.

### WowUp via GitHub

Generate the [WowUp metadata](https://wowup.io/guide/wowup/hub) from the tested
release ZIP. For example, from the repository root run

```sh
python3 scripts/package.py --wowup dist/v0.1.3/RallyCall-0.1.3.zip
```

Use the actual path for each version. Keep one release per output folder. The command
validates the package and writes `release.json` beside it without rebuilding the ZIP.
Attach both files to the same GitHub Release. Check that the published manifest names
the exact ZIP, lists the `forever` flavor and matches the packaged TOC interface number.

Verify [Install from URL](https://wowup.io/guide/get-addons/overview) with WoW Forever
selected and the repository URL `https://github.com/SoaringLabs/RallyCall`. A direct ZIP
link is a one-time install. Check [Hub search](https://wowup.io/addons) separately before
advertising search availability.

## In-game notices

Keep only the current release in `UPDATE_CONTENT`. Omit unused fields in both languages.
Use at least one headline, introduction, step, hint or change. For a fixes-only release,
a section and a list of label/description pairs are enough.

```lua
UPDATE_CONTENT = {
    section = "Fixes",
    changes = {
        { "Search", "Results refresh after changing filters." },
        { "Settings", "The selected tab stays open when you resize the window." },
    },
},
```

For a featured change, add any of the following fields to the same table.

| Field | Value |
| --- | --- |
| `headline` | Main change. Includes the background artwork. |
| `lead` | Short introduction. |
| `example` | A non-interactive row such as `{ context = "Group list", secondary = "Whisper", primary = "Intro" }`. Use short labels. The secondary action is optional. |
| `steps` | Ordered list of strings. Each entry occupies its own paragraph. |
| `hint` | A note with a gear icon. |
| `section` | Optional heading above `changes`. |
| `changes` | Ordered list of two-string pairs. Labels and descriptions wrap independently. |

Run the Lua and package tests. Check both languages under Settings → About & Help → What’s New.
Existing players should see the notice once after the loading screen clears. Verify title bar
dragging, Escape, and same-version reload. For long notices, scroll to the final item and
confirm that the header and acknowledgment button stay visible. Replay starts at the top.
