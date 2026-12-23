# RallyCall landing page

Hono renders both pages on each request with TypeScript and JSX. English lives at
`/` and Simplified Chinese at `/zh-cn`. The legacy paths `/index.html`,
`/zh-cn.html` and `/zh-cn/` redirect permanently and retain the query string.
The localized HTML, metadata, FAQ and install links work without JavaScript.

## Development

From the repository root with Node.js 24 and pnpm 12, run

```sh
pnpm --dir landing install --frozen-lockfile
pnpm --dir landing dev
```

Open [English](http://127.0.0.1:4174/) or [Simplified Chinese](http://127.0.0.1:4174/zh-cn).
Run `pnpm --dir landing test` for the route, SEO and analytics tests.

## Deployment

Use `landing/` as the application root. [Vercel](index.js) loads the compiled
routes after `tsc` so the deployment includes all JSX modules. [The router](src/routes.ts) exports
the Hono app and serves static files from `public/`. For Node.js, run
`pnpm build` followed by `pnpm start` in that directory. Keep `dist/`, `public/`,
`package.json` and production dependencies together. The server defaults to
`127.0.0.1:4174`. Set `HOST` and `PORT` as needed for the host.

Replace any static-only deployment settings with a Hono runtime. The TypeScript
build emits server modules. Hono handles HTML, robots.txt and sitemap.xml.
Verify both languages, legacy redirects and share images after deployment.

Only the public HTML routes opt into Vercel CDN caching for 24 hours with up
to 7 days of stale content during background revalidation. Keep their output
independent of cookies and user identity. Check repeated GET requests to each
canonical URL for `x-vercel-cache: HIT` after deploying.

## Updating the page

- Edit [the document](src/Page.tsx), [section components](src/components/),
  and [shared translations](public/i18n.js). Only trusted local copy with
  intentional HTML formatting should use `raw()`.
- Styles and interactive behavior live in [site.css](public/site.css) and
  [demo.js](public/demo.js). Keep the DOM IDs used by the demo stable.
- When changing the production domain, update [the origin](src/content.ts)
  and [analytics](public/analytics.js). Keep both social covers in sync with
  [the brand files](../docs/brand/README.md). Update metadata if dimensions change.
- Use the [release checklist](../docs/releases/README.md) for version and channel changes.
  Confirm each public listing before marking it available.
- The demo uses sample listings. Keep player screenshots and local test data out of this directory.
- The favicon is a copy of [the brand SVG](../docs/brand/RallyCall.svg).
  The party illustration and empty-state horn are local PNGs.
  See the [Phosphor Icons license](public/assets/Phosphor-LICENSE.txt) for the UI icons.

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
`command_copy_clicked` (intent only). Run `pnpm --dir landing test`
from the repository root. After deployment, visit the production site with
`?utm_source=rallycall_qa`, switch languages and click a channel. Verify the
pageview and click share a session in Activity, then confirm Web Analytics counts
the session. Exclude that campaign source when measuring organic traffic.

## Release sync and availability

[channels.json](channels.json) records the published GitHub version separately
from NewBeeBox and CurseForge. Update each version only after verifying its
public listing. WowUp remains in testing. The public page never calls the GitHub API.

Publishing a stable release runs **Prepare landing release** against the latest
stable GitHub release. It checks the expected uploaded ZIP and prepares a
`landing/release-vX.Y.Z` branch. Open the compare link in the Actions summary,
review and merge the PR to deploy via Vercel. The repository requires a PR and
does not allow Actions to create one. If assets arrived late, rerun manually
on main. To generate the same diff locally with authenticated GitHub CLI, run
`node landing/scripts/release.mjs` at the repository root. No downgrade is automatic.

**Landing CI** checks builds, tests and the compiled entry on PRs. **Landing
availability** probes production after successful Production deployments,
on demand and at minutes 17 and 47 each hour. Run `node landing/scripts/monitor.mjs`
locally for the same checks. Failures appear in Actions after three attempts.
Notifications depend on GitHub notification settings. The NewBeeBox probe
checks HTTP availability only. Verify the actual listing in its client.

Keep the Google verification meta tag in the server-rendered head. Submit
`https://wow-rallycall.soaring-labs.com/sitemap.xml` for the exact URL prefix
in Search Console. Verification, submission and indexing are separate states.
