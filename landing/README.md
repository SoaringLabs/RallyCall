# RallyCall landing page

The English and Simplified Chinese versions share [index.html](index.html).
The page is static and needs no build step. From the repository root, run

```sh
python3 -m http.server 4174 --bind 127.0.0.1 --directory landing
```

Open [the local preview](http://127.0.0.1:4174/). Serve only this directory when deploying.
Keep asset URLs relative so the page also works under a project subpath.

## Updating the page

- Keep the static English markup and both entries in `I18N` in sync. Check the hero,
  interactive demo, installation cards, manual steps, FAQ, and footer in both languages.
- Use the [release checklist](../docs/releases/README.md) for version and channel changes.
  Confirm each public listing before marking it available.
- The demo uses sample listings. Keep player screenshots and local test data out of this directory.
- The favicon is a copy of [the brand SVG](../docs/brand/RallyCall.svg).
  The party illustration and empty-state horn are local PNGs.
  See the [Phosphor Icons license](assets/Phosphor-LICENSE.txt) for the UI icons.
