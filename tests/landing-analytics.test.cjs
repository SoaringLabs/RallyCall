const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const { test } = require('node:test');
const { runInNewContext } = require('node:vm');

const read = name => readFileSync(join(__dirname, '../landing/public', name), 'utf8');
let html;
test.before(async () => {
  const { default: app } = await import('../landing/src/routes.ts');
  html = await (await app.request('/')).text();
});
const origin = 'https://wow-rallycall.soaring-labs.com';

function page(url = origin, navigator = {}, projectToken = 'phc_test') {
  const events = [];
  const document = {
    currentScript: { dataset: { projectToken } },
    documentElement: { lang: 'en' },
    head: { appendChild(script) { document.sdk = script; } },
    createElement: () => ({}),
    addEventListener(type, handler) { document[type] = handler; },
  };
  const posthog = {
    init(token, config) {
      assert.match(token, /^phc_[a-zA-Z0-9]+$/);
      assert.equal(config.autocapture, false);
      assert.equal(config.disable_session_recording, true);
      config.loaded(this);
    },
    capture(name, data) { events.push([name, data]); },
  };
  runInNewContext(read('analytics.js'), { document, location: { origin: url }, navigator, window: { posthog } });
  function click(dataset, attrs = {}) {
    const control = {
      dataset, id: attrs.id, classList: { contains: name => name === attrs.class },
      getAttribute: key => attrs[key], closest: () => null,
    };
    document.click({ target: { closest: () => control } });
  }
  return { document, events, click };
}

test('previews and privacy signals skip the SDK entirely', () => {
  for (const p of [page('http://localhost:4174'), page('https://preview.vercel.app'),
    page(origin, { doNotTrack: '1' }), page(origin, { globalPrivacyControl: true })]) {
    assert.equal(p.document.sdk, undefined);
    assert.equal(p.document.click, undefined);
  }
});

test('early clicks follow a single pageview and preserve the language at click time', () => {
  const { document, events, click } = page();
  click({}, { href: '#install' });
  document.documentElement.lang = 'zh-CN';
  document.sdk.onload();
  click({ faq: '0' }, { 'aria-expanded': 'false' });
  click({ faq: '0' }, { 'aria-expanded': 'true' });
  click({ unrelated: 'ignore' });
  assert.deepEqual(events.map(([name, data]) => [name, data.language]), [
    ['$pageview', 'en'], ['install_cta_clicked', 'en'], ['faq_opened', 'zh-CN'],
  ]);
});

test('channel cards distinguish fallbacks and guides from direct listings', () => {
  const { document, events, click } = page();
  document.sdk.onload();
  for (const [, channel, destination] of html.matchAll(/data-channel="([^"]+)" data-destination="([^"]+)"/g)) {
    click({ channel, destination });
  }
  assert.deepEqual(events.slice(1).map(([name, data]) => {
    assert.equal(name, 'install_channel_clicked');
    return [data.channel, data.destination];
  }), [
    ['github', 'github_release'], ['newbeebox', 'newbeebox'],
    ['curseforge', 'github_release'], ['wowup', 'wowup_guide'],
  ]);
});

test('production HTML loads analytics once with a configured project', () => {
  const scripts = html.match(/<script[^>]+src="\/analytics[.]js"[^>]*>/g) || [];
  assert.equal(scripts.length, 1);
  const token = scripts[0].match(/data-project-token="([^"]*)"/)?.[1];
  assert.ok(/^phc_[a-zA-Z0-9]{20,}$/.test(token), 'Missing production PostHog project token');
  const { document, events } = page(origin, {}, token);
  document.sdk.onload();
  assert.deepEqual(events.map(([name]) => name), ['$pageview']);
});

test('language changes, demo tabs and copy intent omit input text', () => {
  const { document, events, click } = page();
  document.sdk.onload();
  click({ lang: 'en' }, { class: 'active' });
  click({ lang: 'zh' });
  document.documentElement.lang = 'zh-CN';
  click({ stageFeature: 'whisper', text: 'private' });
  click({}, { id: 'copy-cmd-btn' });
  assert.deepEqual(JSON.parse(JSON.stringify(events.slice(1))), [
    ['language_changed', { language: 'en', to_language: 'zh-CN' }],
    ['demo_tab_clicked', { language: 'zh-CN', feature: 'whisper' }],
    ['command_copy_clicked', { language: 'zh-CN' }],
  ]);
});
