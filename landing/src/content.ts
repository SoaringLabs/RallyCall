import channels from '../channels.json' with { type: 'json' };
import translations from '../public/i18n.js';

export const origin = 'https://wow-rallycall.soaring-labs.com/';
export const pages = [
  { key: 'en', lang: 'en', locale: 'en_US', path: '/', label: 'EN' },
  { key: 'zh', lang: 'zh-CN', locale: 'zh_CN', path: '/zh-cn', label: '中文' },
] as const;

export type Page = typeof pages[number];

export function content(page: Page) {
  const { key, lang, locale, path } = page;
  const t = translations[key];
  const url = new URL(path, origin).href;
  const image = origin + 'assets/cover-' + lang + '.png';
  const [any, noTank, hasTank] = t.tankFilter;
  const [, noHeal, hasHeal] = t.healFilter;
  const tag = 'v' + channels.github;
  const zip = 'RallyCall-' + channels.github + '.zip';
  const values = {
    ...t, ...t.dungeons, any, noTank, hasTank, noHeal, hasHeal,
    listingCount: t.countFn(6), matchCount: t.stageCountFn(4, 4),
    chatTarget: t.stageWhisperPrefix('Aldric'), bodyClass: 'lang-' + key,
    lang, locale, url, image, otherLocale: pages[key === 'en' ? 1 : 0].locale,
    tag, channels,
    statusLabels: { review: t.review, testing: t.testing } as Record<string, string>,
    releaseUrl: 'https://github.com/SoaringLabs/RallyCall/releases/tag/' + tag,
    ctaPrimary: t.ctaPrimary.replace('{tag}', tag),
    footRight: t.footRight.replace('{tag}', tag),
    chBoxMeta: t.chBoxMeta.replace('{boxTag}', 'v' + channels.newbeebox.version),
    chGhDesc: t.chGhDesc.replace('{zip}', zip),
    manStep1: t.manStep1.replace('{zip}', zip),
    origin, chineseUrl: new URL(pages[1].path, origin).href,
  };
  return {
    ...values,
    pages,
    key,
    schema: JSON.stringify({
      '@context': 'https://schema.org', '@type': 'WebPage', url, inLanguage: lang,
      name: t.pageTitle, description: t.description, image,
      mainEntity: {
        '@type': 'SoftwareApplication', name: 'RallyCall', alternateName: '集结号',
        softwareVersion: channels.github, applicationCategory: 'GameApplication', softwareRequirements: 'World of Warcraft: Forever',
        author: { '@type': 'Organization', name: 'SoaringLabs' },
        license: 'https://github.com/SoaringLabs/RallyCall/blob/main/LICENSE',
        offers: { '@type': 'Offer', price: 0, priceCurrency: 'USD', url: url + '#install' },
      },
    }, null, 2).replaceAll('<', '\\u003c'),
  };
}

export type PageProps = { v: ReturnType<typeof content> };
