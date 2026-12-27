const test = require('node:test');
const assert = require('node:assert/strict');
const channels = require('../landing/channels.json');

test('only a stable release with its exact uploaded ZIP can advance GitHub', async () => {
  const { verifiedVersion, releases } = await import('../landing/scripts/release.mjs');
  const name = 'RallyCall-1.10.0.zip';
  const asset = { name, state: 'uploaded', size: 100, browser_download_url: releases + '/download/v1.10.0/' + name };
  const release = { tag_name: 'v1.10.0', draft: false, prerelease: false, assets: [asset] };
  assert.equal(verifiedVersion(release, '1.9.9'), '1.10.0');
  assert.equal(verifiedVersion(release, '1.10.0'), '1.10.0');
  assert.throws(() => verifiedVersion(release, '2.0.0'), /downgrade/);
  for (const patch of [{ draft: true }, { prerelease: true }, { tag_name: 'v1.10.0-beta' },
    { assets: [] }, ...[{ size: 0 }, { name: 'other.zip' }, { state: 'new' },
      { browser_download_url: 'https://example.org' }].map(a => ({ assets: [{ ...asset, ...a }] }))]) {
    assert.throws(() => verifiedVersion({ ...release, ...patch }, '1.9.9'));
  }
});

test('both locales use the published GitHub version and independent channel states', async () => {
  const { default: app } = await import('../landing/src/routes.ts');
  for (const version of [channels.github, channels.newbeebox.version, channels.curseforge.version]) assert.match(version, /^\d+\.\d+\.\d+$/);
  assert.equal(channels.curseforge.url, 'https://www.curseforge.com/wow/addons/rallycall-group-finder-for-wow-forever');
  for (const path of ['/', '/zh-cn']) {
    const html = await (await app.request(path)).text();
    assert.doesNotMatch(html, /\{(tag|boxTag|zip)\}/);
    assert.doesNotMatch(html, /wowup/i);
    assert.deepEqual(Array.from(html.matchAll(/data-channel="([^"]+)"/g), m => m[1]),
      ['curseforge', 'github', 'newbeebox']);
    assert.ok(html.includes('name="google-site-verification"'));
    assert.ok(html.includes('href="' + channels.newbeebox.url + '"'));
    assert.ok(html.includes(' · v' + channels.newbeebox.version + '</div>'));
    const card = html.split('<article class="channel-card available">').find(part => part.includes('<h3>CurseForge</h3>'))?.split('</article>')[0];
    assert.ok(card?.includes('href="' + channels.curseforge.url + '"'));
    assert.ok(card.includes(' · v' + channels.curseforge.version + '</div>'));
    assert.ok(card.includes(path === '/' ? 'Open CurseForge' : '前往 CurseForge'));
    assert.equal(html.split('RallyCall-' + channels.github + '.zip').length - 1, 2);
    assert.equal(html.split('href="https://github.com/SoaringLabs/RallyCall/releases/tag/v' + channels.github + '"').length - 1, 1);
    assert.ok(html.includes('class="footer-badge">v' + channels.github + '</span>'));
    assert.ok(html.match(/id="foot-right">([^<]+)<\/span>/)[1].endsWith('v' + channels.github));
  }
});
