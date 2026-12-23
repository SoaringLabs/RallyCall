import { raw } from 'hono/html';
import type { PageProps } from '../content.ts';

export function Install({ v }: PageProps) {
  return (
    <section class="band band-light" id="install">
      <div class="container">
        <div class="sec-head">
          <div>
            <div class="sec-kicker">{v.instKicker}</div>
            <h2 class="sec-title">{v.instTitle}</h2>
          </div>
          <p class="sec-lead">{v.instLead}</p>
        </div>

        <div class="channels-grid">
                <article class="channel-card available">
            <div class="channel-head">
              <span class="channel-icon" aria-hidden="true">GH</span>
              <span class="badge-pill badge-available"><span class="status-dot"></span><span>{v.badgeAvailable}</span></span>
            </div>
            <h3>GitHub</h3>
            <p>{v.chGhDesc}</p>
            <div class="channel-slot">SoaringLabs/RallyCall · v0.1.3</div>
            <a data-channel="github" data-destination="github_release" class="channel-btn live" href="https://github.com/SoaringLabs/RallyCall/releases/tag/v0.1.3" target="_blank" rel="noreferrer">
              <span>{v.chGhBtn}</span>
            </a>
          </article>

          <article class="channel-card available">
            <div class="channel-head">
              <span class="channel-icon" aria-hidden="true">NB</span>
              <span class="badge-pill badge-available"><span class="status-dot"></span><span>{v.badgeAvailable}</span></span>
            </div>
            <h3>{v.chBoxName}</h3>
            <p>{v.chBoxDesc}</p>
            <div class="channel-slot">{v.chBoxMeta}</div>
            <a data-channel="newbeebox" data-destination="newbeebox" class="channel-btn live" href="https://www.wclbox.com/games/1/PluginItem/47738?version=9" target="_blank" rel="noreferrer">
              <span>{v.chBoxBtn}</span>
            </a>
          </article>

                <article class="channel-card mock">
            <div class="channel-head">
              <span class="channel-icon" aria-hidden="true">CF</span>
              <span class="badge-pill badge-mock">{v.badgeCf}</span>
            </div>
            <h3>CurseForge</h3>
            <p>{v.chCfDesc}</p>
            <a data-channel="curseforge" data-destination="github_release" class="channel-btn placeholder" href="https://github.com/SoaringLabs/RallyCall/releases/tag/v0.1.3" target="_blank" rel="noreferrer">{v.cfFallback}</a>
          </article>

                <article class="channel-card mock">
            <div class="channel-head">
              <span class="channel-icon" aria-hidden="true">WU</span>
              <span class="badge-pill badge-mock">{v.badgeWu}</span>
            </div>
            <h3>WowUp</h3>
            <p>{v.chWuDesc}</p>
            <a data-channel="wowup" data-destination="wowup_guide" class="channel-btn placeholder" href="https://wowup.io/guide/get-addons/overview" target="_blank" rel="noreferrer">{v.wuGuide}</a>
          </article>
        </div>


        <div class="compact-status" aria-label={v.gameStatus}>
          <div>
            <strong>{v.statusCurLabel}</strong>
            <span>{v.statusCurVal}</span>
          </div>
          <div>
            <strong>{v.languageLabel}</strong>
            <span>{v.languageValue}</span>
          </div>
        </div>

        <div class="manual-strip">
          <div class="manual-steps">
            <span>{raw(v.manStep1)}</span>
            <span>{raw(v.manStep2)}</span>
            <span>{raw(v.manStep3)}</span>
          </div>
          <button class="copy-cmd-btn" type="button" id="copy-cmd-btn">{v.copyCmd}</button>
        </div>
      </div>
    </section>
  );
}
