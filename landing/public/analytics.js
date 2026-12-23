// Production website only. No tracking in the addon, local demos or PR previews.
(() => {
  if (location.origin !== 'https://wow-rallycall.soaring-labs.com' ||
      navigator.globalPrivacyControl || navigator.doNotTrack === '1') return;

  const projectToken = document.currentScript.dataset.projectToken;
  if (!projectToken) return;
  const initialLanguage = document.documentElement.lang;
  const pending = [];
  let client;
  function capture(event, properties) {
    const data = { language: document.documentElement.lang, ...properties };
    if (client) client.capture(event, data);
    else if (pending.length < 20) pending.push([event, data]);
  }

  // Listen before the demo replaces its controls. Never read input or link text.
  document.addEventListener('click', event => {
    const el = event.target.closest('button, a');
    if (!el) return;
    const { channel, destination, lang, stageFeature, faq } = el.dataset;
    if (channel) {
      capture('install_channel_clicked', { channel, destination });
    } else if (el.getAttribute('href') === '#install') {
      const placement = el.closest('header') ? 'header' : el.closest('footer') ? 'footer'
        : el.closest('#mobile-drawer') ? 'mobile' : 'hero';
      capture('install_cta_clicked', { placement });
    } else if (lang && !el.classList.contains('active')) {
      capture('language_changed', { to_language: lang === 'zh' ? 'zh-CN' : 'en' });
    } else if (stageFeature) {
      capture('demo_tab_clicked', { feature: stageFeature });
    } else if (faq && el.getAttribute('aria-expanded') === 'false') {
      capture('faq_opened', { question_index: Number(faq) });
    } else if (el.id === 'copy-cmd-btn') {
      capture('command_copy_clicked');
    }
  }, true);

  const sdk = document.createElement('script');
  sdk.src = 'https://us-assets.i.posthog.com/static/array.js';
  sdk.async = true;
  sdk.onload = () => {
    window.posthog.init(projectToken, {
      api_host: 'https://us.i.posthog.com',
      persistence: 'sessionStorage',
      person_profiles: 'never',
      autocapture: false,
      capture_pageview: false,
      capture_pageleave: true,
      disable_session_recording: true,
      disable_surveys: true,
      disable_heatmaps: true,
      capture_exceptions: false,
      advanced_disable_flags: true,
      disable_external_dependency_loading: true,
      mask_all_text: true,
      mask_all_element_attributes: true,
      loaded(instance) {
        client = instance;
        client.capture('$pageview', { language: initialLanguage });
        for (const args of pending) client.capture(...args);
        pending.length = 0;
      },
    });
  };
  document.head.appendChild(sdk);
})();
