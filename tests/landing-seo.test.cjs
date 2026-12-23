const test = require('node:test');
const assert = require('node:assert/strict');
const application = import('../landing/src/routes.ts');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');

async function read(path) {
  const { default: app } = await application;
  const response = await app.request('/' + path);
  assert.equal(response.status, 200);
  return response.text();
}
const origin = 'https://wow-rallycall.soaring-labs.com/';

test('crawler routes list only canonical pages', async () => {
  assert.ok((await read('robots.txt')).includes('Sitemap: ' + origin + 'sitemap.xml'));
  assert.deepEqual([...(await read('sitemap.xml')).matchAll(/<loc>(.*?)<\/loc>/g)].map(m => m[1]),
    [origin, origin + 'zh-cn']);
});

for (const [lang, path, phrase] of [
  ['en', '', 'Group Finder addon'],
  ['zh-CN', 'zh-cn', '组队插件'],
]) {
  test(lang + ' is independently crawlable and shareable', async () => {
    const html = await read(path);
    assert.ok(html.includes(`<html lang="${lang}">`));
    assert.ok(html.includes(`rel="canonical" href="${origin}${path}"`));
    for (const [locale, url] of [['en', origin], ['zh-CN', origin + 'zh-cn'], ['x-default', origin]]) {
      assert.ok(html.includes(`rel="alternate" hreflang="${locale}" href="${url}"`));
    }
    assert.equal(html.match(/<h1\b/g).length, 1);
    const heading = html.match(/<h1\b[^>]*>([^]*?)<\/h1>/)[1];
    assert.match(heading, /RallyCall/);
    assert.ok(heading.includes(lang === 'en' ? 'WoW Forever LFG Addon' : '魔兽世界无限服组队插件'));
    assert.ok(html.split('<body')[1].includes(phrase));
    assert.ok(html.includes('hreflang="en" href="/"'));
    assert.ok(html.includes('hreflang="zh-CN" href="/zh-cn"'));
    assert.equal(html.match(/class="faq-panel"/g).length, 3);
    assert.doesNotMatch(html, /{{\w+}}|noindex/);
    const data = JSON.parse(html.match(/<script type="application\/ld\+json">([^]*?)<\/script>/)[1]);
    assert.equal(data.inLanguage, lang);
    assert.equal(data.url, origin + path);
    assert.equal(data.name, html.match(/<title>(.*?)<\/title>/)[1]);
    assert.equal(data.description, html.match(/name="description" content="([^"]+)"/)[1]);
    assert.equal(data.image, origin + 'assets/cover-' + lang + '.png');
    assert.ok(html.includes(`property="og:image" content="${data.image}"`));
    assert.ok(html.includes(`property="og:url" content="${data.url}"`));
    assert.ok(html.includes('name="twitter:card" content="summary_large_image"'));
    for (const [field, value] of Object.entries({ title: data.name, description: data.description, image: data.image })) {
      assert.ok(html.includes(`name="twitter:${field}" content="${value}"`));
    }
    assert.equal(data.mainEntity.name, 'RallyCall');
    assert.equal(data.mainEntity.offers.url, data.url + '#install');
    assert.ok(html.includes('id="install"'));
    const png = readFileSync(join(__dirname, '../landing/public', new URL(data.image).pathname));
    assert.deepEqual([png.readUInt32BE(16), png.readUInt32BE(20)], [2400, 1120]);
  });
}
