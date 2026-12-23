import { raw } from 'hono/html';
import type { PageProps } from '../content.ts';

export function Hero({ v }: PageProps) {
  return (
    <section class="hero" id="top">
      <div class="hero-rails" aria-hidden="true">
        <span class="crop-mark crop-tl"></span>
        <span class="crop-mark crop-tr"></span>
      </div>

      <div class="verm-slash-wrap" aria-hidden="true">
        <div class="verm-slash"></div>
      </div>

      <div class="hero-main">
        <div class="masthead-wrap" aria-hidden="true">
          <svg class="masthead-svg" viewBox="0 0 1360 286" preserveAspectRatio="xMidYMid meet">
            <text class="masthead-text" x="680" y="264" text-anchor="middle" font-size="318" textLength="1352" lengthAdjust="spacingAndGlyphs">RALLYCALL</text>
          </svg>
        </div>

        <div class="hero-grid">
          <div class="editorial">
            <h1 class="hero-title" id="headline">
              <span class="kicker">
                <span class="kicker-dot"></span>
                <span>{v.kicker}</span>
              </span>
              <span class="headline">{raw(v.headline)}</span>
            </h1>

            <p class="subtitle">{v.subtitle}</p>

            <div class="cta-row">
              <a class="btn-primary" href="#install">
                <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v13m-6-5 6 6 6-6M4 20h16"/></svg>
                <span>{v.ctaPrimary}</span>
              </a>
              <a class="btn-secondary" href="#how-it-works">{v.ctaSecondary}</a>
            </div>

            <div class="hero-status-bar">
              <span class="status-chip live"><span class="status-dot"></span><span>{v.chipScope}</span></span>
              <span class="status-chip">{v.chipNoAddon}</span>
              <span class="status-chip">MIT</span>
            </div>
          </div>

                <div class="visual-stage">
            <div class="stage-slash" aria-hidden="true"></div>
            <div class="party-art-wrap">
              <img class="party-art" src="/assets/party-cutout.png" alt="" width="707" height="282" fetchpriority="high" />
            </div>

            <section class="addon" data-nosnippet aria-label={v.addonPreview}>
              <div class="addon-head">
                <div class="addon-head-left">
                  <span class="addon-brand">
                    <svg viewBox="0 0 128 128" fill="none" aria-hidden="true">
                      <path fill="#EFECE4" d="M111.05,59.10 96.60,113.29 79.93,83.69 87.04,61.82Z"/>
                      <path fill="#EFECE4" d="M87.00,110.00 31.00,113.00 54.00,88.00 77.00,88.00Z"/>
                      <path fill="#EFECE4" d="M31.16,102.85 11.00,50.52 41.89,64.67 49.00,86.54Z"/>
                      <path fill="#EFECE4" d="M20.71,47.54 64.25,12.20 60.33,45.94 41.73,59.46Z"/>
                      <path fill="#EF4626" d="M73.02,16.46 120.09,46.95 85.98,53.06 75.76,51.82 68.18,40.13Z"/>
                      <path fill="#FFA256" d="M70.47,59.10 69.59,67.12 73.71,75.05 64.88,73.59 56.36,78.52 58.41,68.88 54.29,60.95 63.12,62.41Z"/>
                    </svg>
                    <span id="addon-title">{v.addonTitle}</span>
                  </span>

                  <div class="addon-tabs" role="tablist">
                    <button class="addon-tab active" type="button" data-tab="groups">
                      <svg viewBox="0 0 256 256" fill="currentColor" aria-hidden="true"><path d="M255.76,184.42A8,8,0,0,1,248,192H208a8,8,0,0,1-7.43-5,52,52,0,0,0-26.25-27.71,4,4,0,0,1-.64-6.85,43.91,43.91,0,0,0,12.16-14.22,4,4,0,0,1,4.82-1.85A40.1,40.1,0,0,1,216,144c1.38,0,2.74-.08,4.08-.21a4,4,0,0,1,3.34,1.25A67.55,67.55,0,0,1,255.76,184.42ZM82.22,152.44a4,4,0,0,1-.64,6.85A52,52,0,0,0,55.43,187,8,8,0,0,1,48,192H8a8,8,0,0,1-7.76-7.58A67.55,67.55,0,0,1,32.58,145a4,4,0,0,1,3.34-1.25c1.34.13,2.7.21,4.08.21a40.1,40.1,0,0,1,25.34-7.63,4,4,0,0,1,4.82,1.85A43.91,43.91,0,0,0,82.22,152.44ZM196,120a32,32,0,1,0-32-32A32,32,0,0,0,196,120ZM60,120a32,32,0,1,0-32-32A32,32,0,0,0,60,120Zm68-24a44,44,0,1,0,44,44A44,44,0,0,0,128,96Zm0,96a71.93,71.93,0,0,0-60.68,33.29A8,8,0,0,0,74,236H182a8,8,0,0,0,6.68-10.71A71.93,71.93,0,0,0,128,192Z"/></svg>
                      <span id="tab-groups">{v.tabGroups}</span>
                    </button>
                    <button class="addon-tab" type="button" data-tab="players">
                      <svg viewBox="0 0 256 256" fill="currentColor" aria-hidden="true"><path d="M230.93,220a8,8,0,0,1-6.93,4H32a8,8,0,0,1-6.92-12c15.23-26.33,38.7-45.21,66.09-54.16a72,72,0,1,1,73.66,0c27.39,8.95,50.86,27.83,66.09,54.16A8,8,0,0,1,230.93,220Z"/></svg>
                      <span id="tab-players">{v.tabPlayers}</span>
                    </button>
                  </div>
                </div>

                <div class="addon-head-right">
                  <button class="addon-create-btn" type="button" id="btn-create">
                    <svg width="11" height="11" viewBox="0 0 256 256" fill="none" stroke="currentColor" stroke-width="22" stroke-linecap="round" aria-hidden="true"><line x1="40" y1="128" x2="216" y2="128"/><line x1="128" y1="40" x2="128" y2="216"/></svg>
                    <span id="btn-create-label">{v.btnCreate}</span>
                  </button>
                  <span class="addon-vdiv"></span>
                  <button class="addon-icon-btn" type="button" aria-label={v.settings}>
                    <svg width="14" height="14" viewBox="0 0 256 256" fill="none" stroke="currentColor" stroke-width="18" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="128" cy="128" r="40"/><path d="M130.05,206.11c-1.34,0-2.69,0-4,0L94,224a104.61,104.61,0,0,1-34.11-19.2l-.12-36c-.71-1.12-1.38-2.25-2-3.41L25.9,147.24a99.15,99.15,0,0,1,0-38.46l31.84-18.1c.65-1.15,1.32-2.29,2-3.41l.16-36A104.58,104.58,0,0,1,94,32l32,17.89c1.34,0,2.69,0,4,0L162,32a104.61,104.61,0,0,1,34.11,19.2l.12,36c.71,1.12,1.38,2.25,2,3.41l31.85,18.14a99.15,99.15,0,0,1,0,38.46l-31.84,18.1c-.65,1.15-1.32,2.29-2,3.41l-.16,36A104.58,104.58,0,0,1,162,224Z"/></svg>
                  </button>
                  <button class="addon-icon-btn" type="button" aria-label={v.close}>
                    <svg width="13" height="13" viewBox="0 0 256 256" fill="none" stroke="currentColor" stroke-width="20" stroke-linecap="round" aria-hidden="true"><line x1="200" y1="56" x2="56" y2="200"/><line x1="200" y1="200" x2="56" y2="56"/></svg>
                  </button>
                </div>
              </div>

              <div class="addon-toolbar">
                <select class="dungeon-select" id="dungeon-select" aria-label={v.dungeon}>
                  <option value="scholo">{v.scholo}</option>
                  <option value="strat">{v.strat}</option>
                  <option value="brd">{v.brd}</option>
                </select>

                <span class="addon-vdiv" id="toolbar-vdiv"></span>

                <div class="filter-group" id="tank-filter-wrap">
                  <span id="tank-filter-icon"></span>
                  <div class="seg" data-filter="tank">
                    <button class="seg-btn active" type="button" data-val="any">{v.any}</button>
                    <button class="seg-btn" type="button" data-val="none">{v.noTank}</button>
                    <button class="seg-btn" type="button" data-val="has">{v.hasTank}</button>
                  </div>
                </div>

                <div class="filter-group" id="heal-filter-wrap">
                  <span id="heal-filter-icon"></span>
                  <div class="seg" data-filter="heal">
                    <button class="seg-btn active" type="button" data-val="any">{v.any}</button>
                    <button class="seg-btn" type="button" data-val="none">{v.noHeal}</button>
                    <button class="seg-btn" type="button" data-val="has">{v.hasHeal}</button>
                  </div>
                </div>

                <button class="refresh-btn" type="button" id="btn-refresh">
                  <svg width="12" height="12" viewBox="0 0 256 256" fill="none" stroke="currentColor" stroke-width="20" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="176 104 224 104 224 56"/><path d="M65.8,65.8a87.9,87.9,0,0,1,124.4,0L224,104"/><polyline points="80 152 32 152 32 200"/><path d="M190.2,190.2a87.9,87.9,0,0,1-124.4,0L32,152"/></svg>
                  <span id="refresh-label">{v.refresh}</span>
                </button>
              </div>

              <div class="addon-cols" id="addon-cols"></div>
              <div class="addon-rows" id="addon-rows"></div>

              <div class="addon-foot">
                <span id="foot-left">{v.listingCount}</span>
                <span id="foot-right">{v.footRight}</span>
              </div>
            </section>
          </div>
        </div>
      </div>

      <div class="ticker" aria-hidden="true">
        <div class="ticker-track" id="ticker-track"></div>
      </div>
    </section>
  );
}
