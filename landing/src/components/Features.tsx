import { raw } from 'hono/html';
import type { PageProps } from '../content.ts';

export function Features({ v }: PageProps) {
  return (
    <section class="band band-dark stage-band" id="how-it-works">
      <span class="stage-crop stage-crop-tl" aria-hidden="true"></span>
      <span class="stage-crop stage-crop-tr" aria-hidden="true"></span>
      <span class="stage-crop stage-crop-bl" aria-hidden="true"></span>
      <span class="stage-crop stage-crop-br" aria-hidden="true"></span>

      <div class="container">
        <div class="feature-stage-grid">
                <div class="stage-editorial">
            <div class="sec-kicker">{v.howKicker}</div>
            <h2 class="stage-title">{raw(v.howTitle)}</h2>
            <div class="leader-banner">
              <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="20 6 9 17 4 12"/></svg>
              <span>{v.howCallout}</span>
            </div>

            <div class="stage-nav" id="stage-nav" role="tablist" aria-label={v.featureTour}>
              <button class="stage-nav-item active" type="button" role="tab" id="stage-tab-roles" aria-selected="true" aria-controls="stage-closeup" tabindex={0} data-stage-feature="roles">
                <span class="stage-nav-num">01</span>
                <span class="stage-nav-body">
                  <span class="stage-nav-title">{v.stageF1Title}</span>
                </span>
                <span class="stage-nav-arrow" aria-hidden="true">→</span>
              </button>

              <button class="stage-nav-item" type="button" role="tab" id="stage-tab-roster" aria-selected="false" aria-controls="stage-closeup" tabindex={-1} data-stage-feature="roster">
                <span class="stage-nav-num">02</span>
                <span class="stage-nav-body">
                  <span class="stage-nav-title">{v.stageF2Title}</span>
                </span>
                <span class="stage-nav-arrow" aria-hidden="true">→</span>
              </button>

              <button class="stage-nav-item" type="button" role="tab" id="stage-tab-whisper" aria-selected="false" aria-controls="stage-closeup" tabindex={-1} data-stage-feature="whisper">
                <span class="stage-nav-num">03</span>
                <span class="stage-nav-body">
                  <span class="stage-nav-title">{v.stageF3Title}</span>
                </span>
                <span class="stage-nav-arrow" aria-hidden="true">→</span>
              </button>
            </div>
          </div>

                <div class="stage-closeup-wrap" id="how-gallery" tabindex={-1}>
            <div class="stage-accent-slash" aria-hidden="true"></div>

            <div class="stage-closeup" data-nosnippet id="stage-closeup" role="tabpanel" aria-labelledby="stage-tab-roles" data-active-feature="roles">
              <div class="stage-specimen-bar">
                <span class="stage-specimen-left">
                  <span class="stage-live-dot" aria-hidden="true"></span>
                  <span>{v.stageSpecLeft}</span>
                </span>
              </div>

                        <div class="stage-zone stage-filter-bar" data-stage-zone="roles">
                <div class="stage-filter-group">
                  <span id="stage-tank-icon"></span>
                  <div class="stage-seg" role="group" aria-label={v.tankLabel} data-stage-filter="tank">
                    <button class="stage-seg-btn active" type="button" aria-pressed="true" data-val="any">{v.any}</button>
                    <button class="stage-seg-btn" type="button" aria-pressed="false" data-val="none">{v.noTank}</button>
                    <button class="stage-seg-btn" type="button" aria-pressed="false" data-val="has">{v.hasTank}</button>
                  </div>
                </div>

                <div class="stage-filter-group">
                  <span id="stage-heal-icon"></span>
                  <div class="stage-seg" role="group" aria-label={v.healLabel} data-stage-filter="heal">
                    <button class="stage-seg-btn active" type="button" aria-pressed="true" data-val="any">{v.any}</button>
                    <button class="stage-seg-btn" type="button" aria-pressed="false" data-val="none">{v.noHeal}</button>
                    <button class="stage-seg-btn" type="button" aria-pressed="false" data-val="has">{v.hasHeal}</button>
                  </div>
                </div>

                <div class="stage-filter-meta">
                  <span class="stage-count-pill" id="stage-match-count">{v.matchCount}</span>
                  <button class="stage-reset-btn" type="button" id="stage-filter-reset" hidden>{v.stageReset}</button>
                </div>
              </div>

                        <div class="stage-zone" data-stage-zone="roster">
                <div class="stage-rows" id="stage-rows"></div>
                <div class="stage-roster" id="stage-roster-panel" aria-live="polite"></div>
              </div>

                        <div class="stage-zone stage-chat-bar" id="stage-chat-bar" data-stage-zone="whisper">
                <div class="stage-chat-idle" id="stage-chat-idle">
                  <span class="stage-chat-idle-text">
                    <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#EB8BE8" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg>
                    <span id="stage-chat-recipient"></span>
                  </span>
                  <button class="stage-chat-try-btn" type="button" id="stage-chat-try">{v.stageChatTry}</button>
                </div>

                <div class="stage-chat-active" id="stage-chat-active">
                  <div class="stage-chat-top">
                    <span class="stage-chat-label">{v.stageChatLabel}</span>
                    <div class="stage-chat-top-right">
                      <span class="stage-chat-status" id="stage-chat-status">{v.stageChatStatus}</span>
                      <button class="stage-chat-close" type="button" id="stage-chat-close" aria-label={v.closeChat}>×</button>
                    </div>
                  </div>
                  <div class="stage-chat-editbox">
                    <span class="stage-chat-target" id="stage-chat-target">{v.chatTarget}</span>
                    <input class="stage-chat-input" type="text" id="stage-chat-input" value="" aria-label={v.whisperPreview} />
                  </div>
                  <p class="stage-chat-hint" id="stage-chat-hint">{v.stageChatHint}</p>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
