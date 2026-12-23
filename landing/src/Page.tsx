import { html, raw } from 'hono/html';
import { content, type Page } from './content.ts';
import { Navigation } from './components/Navigation.tsx';
import { Hero } from './components/Hero.tsx';
import { Features } from './components/Features.tsx';
import { Install } from './components/Install.tsx';
import { FAQ } from './components/FAQ.tsx';
import { Footer } from './components/Footer.tsx';

export function renderPage(page: Page) {
  const v = content(page);
  return html`<!doctype html>${(
    <html lang={v.lang}>
      <head>
        <meta charset="utf-8" />
        <meta name="google-site-verification" content="_tMKe4g5wixmybH8JvlmJlBFLSGqveexjId_A3p80Z4" />
        <meta name="viewport" content="width=device-width, initial-scale=1" />
        <title>{v.pageTitle}</title>
        <meta name="description" content={v.description} />
        <link rel="canonical" href={v.url} />
        <link rel="alternate" hreflang="en" href={v.origin} />
        <link rel="alternate" hreflang="zh-CN" href={v.chineseUrl} />
        <link rel="alternate" hreflang="x-default" href={v.origin} />
        <meta property="og:type" content="website" />
        <meta property="og:site_name" content="RallyCall" />
        <meta property="og:locale" content={v.locale} />
        <meta property="og:locale:alternate" content={v.otherLocale} />
        <meta property="og:url" content={v.url} />
        <meta property="og:title" content={v.pageTitle} />
        <meta property="og:description" content={v.description} />
        <meta property="og:image" content={v.image} />
        <meta property="og:image:width" content="2400" />
        <meta property="og:image:height" content="1120" />
        <meta property="og:image:alt" content={v.imageAlt} />
        <meta name="twitter:card" content="summary_large_image" />
        <meta name="twitter:title" content={v.pageTitle} />
        <meta name="twitter:description" content={v.description} />
        <meta name="twitter:image" content={v.image} />
        <meta name="twitter:image:alt" content={v.imageAlt} />
        <link rel="icon" type="image/svg+xml" href="/assets/RallyCall.svg" />
        <link rel="stylesheet" href="/site.css" />
        <noscript><style>{'.faq-item .faq-panel { display: block; } .faq-plus { display: none; }'}</style></noscript>
        <script type="application/ld+json">
        {raw(v.schema)}
        </script>
      </head>
      <body class={v.bodyClass}>
        <Navigation v={v} />
        <main>
          <Hero v={v} />
          <Features v={v} />
          <Install v={v} />
          <FAQ v={v} />
        </main>
        <Footer v={v} />
        <script type="module" src="/demo.js"></script>
        <script src="/analytics.js" data-project-token="phc_scm4tw4mkjeN9u9F8fE55RwsmLPszXiXSvceHwYLqUEt" defer></script>
      </body>
    </html>
  )}`;
}
