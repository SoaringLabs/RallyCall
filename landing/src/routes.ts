import { Hono } from 'hono';
import { serveStatic } from '@hono/node-server/serve-static';
import { origin, pages } from './content.ts';
import { renderPage } from './Page.tsx';

const app = new Hono();

for (const page of pages) {
  app.get(page.path, c => {
    c.header('Vercel-CDN-Cache-Control', 's-maxage=86400, stale-while-revalidate=604800');
    return c.html(renderPage(page));
  });
}

for (const [alias, target] of [
  ['/index.html', '/'],
  ['/zh-cn.html', '/zh-cn'],
  ['/zh-cn/', '/zh-cn'],
] as const) {
  app.get(alias, c => c.redirect(target + new URL(c.req.url).search, 301));
}

app.get('/robots.txt', c => c.text(`User-agent: *
Allow: /

Sitemap: ${origin}sitemap.xml
`));

app.get('/sitemap.xml', c => c.body(`<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${pages.map(p => `  <url><loc>${new URL(p.path, origin)}</loc></url>`).join('\n')}
</urlset>
`, 200, { 'Content-Type': 'application/xml; charset=UTF-8' }));

app.use('*', serveStatic({ root: './public' }));
export default app;
