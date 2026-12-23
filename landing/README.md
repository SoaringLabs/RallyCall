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

## PostHog

Only the production origin loads the SDK. The project token is public. Never put a
personal API key here. Localhost, Vercel previews, Do Not Track and Global Privacy
Control skip the SDK. Anonymous IDs use session storage, so a new tab can count as
another visitor. Autocapture and recording are disabled. Keep demo input out of events.

Use [Web Analytics](https://us.posthog.com/project/839411/web) for traffic and referrers. In Product Analytics, build a funnel
from `$pageview` to `install_channel_clicked` and break down by `channel`.
The optional `install_cta_clicked` step measures navigation to the install section.
Visitors can also scroll there directly. A channel click is neither a download nor
an installation. Update `data-destination` when a fallback or guide becomes a listing.

Other events are `language_changed` (language before the change and `to_language`),
`demo_tab_clicked` (feature), `faq_opened` (zero-based question index) and
`command_copy_clicked` (intent only). Run `node --test tests/landing-analytics.test.cjs`
from the repository root. After deployment, visit the production site with
`?utm_source=rallycall_qa`, switch languages and click a channel. Verify the
pageview and click share a session in Activity, then confirm Web Analytics counts
the session. Exclude that campaign source when measuring organic traffic.
