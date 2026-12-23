import assert from 'node:assert/strict';
import channels from '../channels.json' with { type: 'json' };
import { releases } from './release.mjs';

const origin = 'https://wow-rallycall.soaring-labs.com/';
const tag = 'v' + channels.github;
const zip = 'RallyCall-' + channels.github + '.zip';
const listing = releases + '/tag/' + tag;

async function check(path, type, inspect, external = false) {
  const url = new URL(path, origin);
  for (let attempt = 1; ; attempt++) {
    try {
      const response = await fetch(url, {
        signal: AbortSignal.timeout(15000), redirect: external ? 'follow' : 'error',
      });
      assert.equal(response.status, 200, url.href + ' HTTP ' + response.status);
      assert.match(response.headers.get('content-type') || '', type);
      const bytes = Buffer.from(await response.arrayBuffer());
      assert.ok(bytes.length);
      inspect?.(bytes, response);
      console.log('OK', url.href);
      return;
    } catch (error) {
      if (attempt === 3) throw new Error(url.href + ' failed', { cause: error });
      await new Promise(resolve => setTimeout(resolve, attempt * 5000));
    }
  }
}

const checks = [
  check('robots.txt', /^text\/plain/, b => assert.ok(b.includes('Sitemap: ' + origin + 'sitemap.xml'))),
  check('sitemap.xml', /^application\/xml/, b => {
    for (const path of ['', 'zh-cn']) assert.ok(b.includes('<loc>' + origin + path + '</loc>'));
  }),
  check('site.css', /^text\/css/),
  check('demo.js', /javascript/),
  check('i18n.js', /javascript/),
  check(releases + '/latest', /^text\/html/, (_, response) =>
    assert.equal(response.url, listing, 'Published release differs from the website'), true),
  check(listing, /^text\/html/, null, true),
  check(releases + '/download/' + tag + '/' + zip, /octet-stream|zip/,
    b => assert.equal(b.readUInt32LE(), 0x04034b50), true),
  check(channels.newbeebox.url, /^text\/html/, null, true),
];
for (const [path, lang] of [['', 'en'], ['zh-cn', 'zh-CN']]) {
  checks.push(check(path, /^text\/html/, b => {
    for (const part of ['<html lang="' + lang + '">', 'rel="canonical" href="' + origin + path + '"',
      'href="' + listing + '"', 'href="' + channels.newbeebox.url + '"',
      'href="' + channels.curseforge.url + '"', zip, 'id="install"']) {
      assert.ok(b.includes(part), 'Missing ' + part);
    }
  }), check('assets/cover-' + lang + '.png', /^image\/png/, b => assert.equal(b.toString('ascii', 1, 4), 'PNG')));
}
for (const result of await Promise.allSettled(checks)) {
  if (result.status === 'rejected') {
    console.error(result.reason);
    process.exitCode = 1;
  }
}
