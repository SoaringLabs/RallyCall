const test = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync, readdirSync } = require('node:fs');
const { join } = require('node:path');

const root = join(__dirname, '../landing/public');
const application = import('../landing/src/routes.ts');

test('SSR and crawler routes return the expected media types', async () => {
  const { default: app } = await application;
  for (const [path, type] of [
    ['/?utm_source=test', 'text/html'],
    ['/zh-cn', 'text/html'],
    ['/robots.txt', 'text/plain'],
    ['/sitemap.xml', 'application/xml'],
  ]) {
    const response = await app.request(path);
    assert.equal(response.status, 200, path);
    assert.equal(response.headers.get('content-type').split(';')[0], type);
    if (type === 'text/html') {
      const html = await response.text();
      assert.ok(html.startsWith('<!doctype html>'));
      assert.doesNotMatch(html, /zh-cn[.]html|index[.]html/);
      assert.match(html, /<script type="module" src="\/demo.js">/);
    }
  }
});

test('only public SSR pages opt into the Vercel CDN cache', async () => {
  const { default: app } = await application;
  const header = 'Vercel-CDN-Cache-Control';
  for (const path of ['/', '/zh-cn', '/zh-cn?utm_source=test']) {
    const { headers } = await app.request(path);
    assert.equal(headers.get(header), 's-maxage=86400, stale-while-revalidate=604800');
    assert.equal(headers.has('set-cookie'), false);
    assert.equal(headers.has('cache-control'), false);
  }
  for (const path of ['/index.html', '/zh-cn.html', '/robots.txt', '/sitemap.xml', '/demo.js', '/missing']) {
    assert.equal((await app.request(path)).headers.has(header), false, path);
  }
});

test('permanent redirects preserve campaign parameters without a second hop', async () => {
  const { default: app } = await application;
  const query = '?utm_source=qa&ref=a%2Bb';
  for (const [path, target] of [['/zh-cn.html', '/zh-cn'], ['/zh-cn/', '/zh-cn'], ['/index.html', '/']]) {
    const response = await app.request(path + query);
    assert.equal(response.status, 301);
    assert.equal(response.headers.get('location'), target + query);
    assert.equal((await app.request(target + query)).status, 200);
  }
});

test('Hono serves unchanged client files and artwork, and rejects unknown paths', async () => {
  const { default: app } = await application;
  const assets = readdirSync(join(root, 'assets')).filter(name => !name.startsWith('.'));
  for (const file of ['site.css', 'demo.js', 'i18n.js', 'analytics.js', ...assets.map(name => 'assets/' + name)]) {
    const response = await app.request('/' + file);
    assert.equal(response.status, 200, file);
    assert.deepEqual(Buffer.from(await response.arrayBuffer()), readFileSync(join(root, file)), file);
  }
  for (const path of ['/README.md', '/app.mjs', '/assets/missing.png', '/unknown']) {
    assert.equal((await app.request(path)).status, 404, path);
  }
});
