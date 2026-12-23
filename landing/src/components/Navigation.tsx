import type { PageProps } from '../content.ts';

export function Navigation({ v }: PageProps) {
  return (
    <>
      <div class="paper-grain" aria-hidden="true"></div>

      <svg width="0" height="0" style="position:absolute;pointer-events:none" aria-hidden="true">
        <defs>
          <linearGradient id="bronze-ring" x1="0" y1="0" x2="1" y2="1">
            <stop offset="0%" stop-color="#D4B274"/>
            <stop offset="45%" stop-color="#8B6D3D"/>
            <stop offset="100%" stop-color="#453319"/>
          </linearGradient>
          <radialGradient id="enamel-tank" cx="35%" cy="30%" r="72%">
            <stop offset="0%" stop-color="#3374C7"/>
            <stop offset="58%" stop-color="#1A447F"/>
            <stop offset="100%" stop-color="#0D2242"/>
          </radialGradient>
          <radialGradient id="enamel-heal" cx="35%" cy="30%" r="72%">
            <stop offset="0%" stop-color="#2FA35C"/>
            <stop offset="58%" stop-color="#156737"/>
            <stop offset="100%" stop-color="#0A331B"/>
          </radialGradient>
          <radialGradient id="enamel-dps" cx="35%" cy="30%" r="72%">
            <stop offset="0%" stop-color="#B9352B"/>
            <stop offset="58%" stop-color="#781917"/>
            <stop offset="100%" stop-color="#3B0B0A"/>
          </radialGradient>
          <linearGradient id="shield-hi" x1="0" y1="0" x2="1" y2="1">
            <stop offset="0%" stop-color="#F2FAFF"/>
            <stop offset="100%" stop-color="#8BC4F7"/>
          </linearGradient>
          <linearGradient id="shield-lo" x1="0" y1="0" x2="1" y2="1">
            <stop offset="0%" stop-color="#69ACEE"/>
            <stop offset="100%" stop-color="#2D5FA0"/>
          </linearGradient>
          <linearGradient id="blade-steel" x1="0" y1="0" x2="1" y2="1">
            <stop offset="0%" stop-color="#FFFFFF"/>
            <stop offset="55%" stop-color="#D2D9E0"/>
            <stop offset="100%" stop-color="#7B8591"/>
          </linearGradient>
        </defs>
      </svg>

      <header class="topbar">
        <div class="topbar-inner">
          <a class="brand" href="#top">
            <span class="brand-mark">
              <svg viewBox="0 0 128 128" fill="none" aria-hidden="true">
                <defs>
                  <linearGradient id="rc-ivory" x1="16" y1="22" x2="104" y2="112" gradientUnits="userSpaceOnUse">
                    <stop offset="0%" stop-color="#FAF7F0"/><stop offset="55%" stop-color="#ECE6DA"/><stop offset="100%" stop-color="#D2CABE"/>
                  </linearGradient>
                  <linearGradient id="rc-bevel" x1="22" y1="30" x2="96" y2="108" gradientUnits="userSpaceOnUse">
                    <stop offset="0%" stop-color="#C8C0B2"/><stop offset="100%" stop-color="#989083"/>
                  </linearGradient>
                  <linearGradient id="rc-vhi" x1="68" y1="12" x2="116" y2="54" gradientUnits="userSpaceOnUse">
                    <stop offset="0%" stop-color="#FFA256"/><stop offset="48%" stop-color="#FF552F"/><stop offset="100%" stop-color="#E22E1E"/>
                  </linearGradient>
                  <linearGradient id="rc-vlo" x1="72" y1="24" x2="110" y2="58" gradientUnits="userSpaceOnUse">
                    <stop offset="0%" stop-color="#E63622"/><stop offset="100%" stop-color="#A61717"/>
                  </linearGradient>
                  <linearGradient id="rc-core" x1="48" y1="54" x2="76" y2="82" gradientUnits="userSpaceOnUse">
                    <stop offset="0%" stop-color="#FFB668"/><stop offset="100%" stop-color="#FF4728"/>
                  </linearGradient>
                </defs>
                <path fill="url(#rc-ivory)" d="M111.05,59.10 96.60,113.29 79.93,83.69 87.04,61.82Z"/>
                <path fill="url(#rc-bevel)" d="M97.78,61.10 87.30,96.60 79.93,83.69 87.04,61.82Z"/>
                <path fill="url(#rc-ivory)" d="M87.00,110.00 31.00,113.00 54.00,88.00 77.00,88.00Z"/>
                <path fill="url(#rc-bevel)" d="M81.00,98.00 44.00,99.00 54.00,88.00 77.00,88.00Z"/>
                <path fill="url(#rc-ivory)" d="M31.16,102.85 11.00,50.52 41.89,64.67 49.00,86.54Z"/>
                <path fill="url(#rc-bevel)" d="M40.72,93.44 28.34,58.56 41.89,64.67 49.00,86.54Z"/>
                <path fill="url(#rc-ivory)" d="M20.71,47.54 64.25,12.20 60.33,45.94 41.73,59.46Z"/>
                <path fill="url(#rc-bevel)" d="M32.61,53.72 61.96,31.16 60.33,45.94 41.73,59.46Z"/>
                <path fill="url(#rc-vhi)" d="M73.02,16.46 120.09,46.95 85.98,53.06 75.76,51.82 68.18,40.13Z"/>
                <path fill="url(#rc-vlo)" d="M71.41,28.88 101.34,50.63 85.98,53.06 75.76,51.82 68.18,40.13Z"/>
                <path fill="#ffb463" d="M73.02,16.46 91.52,28.42 75.76,51.82 68.18,40.13Z" opacity="0.33"/>
                <path fill="#ffb96b" d="M73.02,16.46 120.09,46.95 89.64,31.01Z"/>
                <path fill="url(#rc-core)" d="M70.47,59.10 69.59,67.12 73.71,75.05 64.88,73.59 56.36,78.52 58.41,68.88 54.29,60.95 63.12,62.41Z"/>
                <path fill="#ffd69a" d="M56.36,78.52 58.41,68.88 54.29,60.95 63.12,62.41 70.47,59.10Z"/>
              </svg>
            </span>
            <span class="brand-name">RallyCall</span>
            <span class="brand-sep"></span>
            <span class="brand-sub">{v.brandSub}</span>
          </a>

          <nav class="nav-links" aria-label={v.primaryNav}>
            <a class="nav-link" href="#how-it-works">{v.navHow}</a>
            <a class="nav-link" href="#install">{v.navInstall}</a>
            <a class="nav-link" href="#faq">{v.navFaq}</a>
          </nav>

          <div class="nav-controls">
            <a class="nav-gh" href="https://github.com/SoaringLabs/RallyCall" target="_blank" rel="noreferrer">GitHub ↗</a>
            <div class="lang-switch" role="group" aria-label={v.languageSwitch}>
              {v.pages.map(p => (
                <a class={p.key === v.key ? 'lang-btn active' : 'lang-btn'} data-lang={p.key}
                   lang={p.lang} hreflang={p.lang} href={p.path}
                   aria-current={p.key === v.key ? 'page' : undefined}>{p.label}</a>
              ))}
            </div>
            <button class="menu-toggle" type="button" id="menu-toggle" aria-expanded="false" aria-label={v.toggleMenu}>
              <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><line x1="3" y1="6" x2="21" y2="6"/><line x1="3" y1="12" x2="21" y2="12"/><line x1="3" y1="18" x2="21" y2="18"/></svg>
            </button>
          </div>
        </div>
      </header>

      <div class="mobile-drawer" id="mobile-drawer" aria-label={v.mobileNav}>
        <div class="mobile-drawer-grid">
          <a href="#how-it-works">{v.navHow}</a>
          <a href="#install">{v.navInstall}</a>
          <a href="#faq">{v.navFaq}</a>
          <a href="https://github.com/SoaringLabs/RallyCall" target="_blank" rel="noreferrer">GitHub ↗</a>
        </div>
      </div>
    </>
  );
}
