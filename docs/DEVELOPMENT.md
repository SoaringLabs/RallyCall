# Development and packaging

[简体中文](DEVELOPMENT.zh-CN.md) · [Back to RallyCall](../README.md)

## Selective SoaringUI build

Before running tests on a fresh checkout, check out [SoaringUI](https://github.com/SoaringLabs/SoaringUI) at the revision in `SoaringUI.lock` and run `python3 scripts/soaring_ui.py /path/to/SoaringUI`. Packaging can also build a missing runtime from a sibling SoaringUI checkout or `SOARINGUI_ROOT`.

`SoaringUI.json` lists the components and textures. The generated `SoaringUI.lua` stays beside the TOC for local testing and is excluded from Git. Both ZIP variants include it and reuse the root textures and licenses. Players need no separate addon.

RallyCall embeds SoaringUI 1.2.0. From the RallyCall root, preview an upgrade with `python3 ../SoaringUI/scripts/soaringui.py upgrade . --dry-run` using a checkout of the target release. After review, replace `--dry-run` with `--pin`. Update the runtime version assertion in `tests/run.lua`, commit the manifest and lock together, and test both packages. The generated Lua stays out of Git.

Settings use `DS.transition` to animate the shade and the 458-unit panel together over 18 units. The panel keeps its own surface so the raid picker can extend beyond the page. A clipped Drawer would crop the menu. The shade background remains independent for opacity previews.

Run these commands from the repository root with Lua 5.1 and Python 3.

```sh
lua5.1 tests/run.lua
lua5.1 tests/run.lua . perf
python3 tests/test_package.py
```

The performance suite uses a simulated clock and client APIs to check widget reuse, roster reads, combat, and idle behavior. Measure elapsed time and memory in game.

| Build | Command | Output |
| --- | --- | --- |
| Release | `python3 scripts/package.py` | `dist/RallyCall-<version>.zip` |
| Development | `python3 scripts/package.py --dev` | `dist/dev/RallyCall-<version>-dev.zip` |

Distribute only the release build. Both builds share the same addon folder and settings, so install one at a time. Neither includes [RallyCallLab](../tools/RallyCallLab/README.md).

The release build ignores development overrides. It uses the client locale and prefers activity names from the game, falling back to bundled translations.

## Preview English in the development build

Run the first command in game to preview English, or the second to restore client defaults. The preview substitutes known display names in RallyCall. It leaves game API responses and player text untouched.

```lua
/run RallyCallDB.devLocale="enUS"; RallyCallDB.apiPreview="enUS"; ReloadUI()
/run RallyCallDB.devLocale=nil; RallyCallDB.apiPreview=nil; ReloadUI()
```

After extracting a build, run `lua5.1 tests/run.lua <addon-directory> release` to verify that overrides are ignored, or use `preview` for the development build. When adding a Lua module, update the TOC, packaging script, and packaging tests together.

## GitHub and CurseForge releases

Read the [release guide](releases/README.md) and [bilingual template](releases/template.md) before drafting or editing a release. Generate the notes with `python3 scripts/release_notes.py docs/releases/vX.Y.Z.json` using the release version.

For CurseForge, use only the generated version label in `curseforge-display-name.txt` as the file Display Name.
