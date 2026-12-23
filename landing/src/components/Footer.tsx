import type { PageProps } from '../content.ts';

export function Footer({ v }: PageProps) {
  return (
    <footer class="site-footer" id="footer">
      <div class="footer-top">
        <div>
          <div class="footer-brand">
            <svg viewBox="0 0 128 128" fill="none" aria-hidden="true">
              <path fill="#EFECE4" d="M111.05,59.10 96.60,113.29 79.93,83.69 87.04,61.82Z"/>
              <path fill="#EFECE4" d="M87.00,110.00 31.00,113.00 54.00,88.00 77.00,88.00Z"/>
              <path fill="#EFECE4" d="M31.16,102.85 11.00,50.52 41.89,64.67 49.00,86.54Z"/>
              <path fill="#EFECE4" d="M20.71,47.54 64.25,12.20 60.33,45.94 41.73,59.46Z"/>
              <path fill="#EF4626" d="M73.02,16.46 120.09,46.95 85.98,53.06 75.76,51.82 68.18,40.13Z"/>
              <path fill="#FFA256" d="M70.47,59.10 69.59,67.12 73.71,75.05 64.88,73.59 56.36,78.52 58.41,68.88 54.29,60.95 63.12,62.41Z"/>
            </svg>
            <span>RallyCall</span>
          </div>
          <p class="footer-desc">{v.footDesc}</p>
          <div class="footer-meta-badges">
            <span class="footer-badge">{v.tag}</span>
            <span class="footer-badge">MIT License</span>
            <span class="footer-badge">{v.footNoTrack}</span>
          </div>
        </div>

        <div class="footer-col">
          <h4>{v.footSecNav}</h4>
          <ul>
            <li><a href="#top">{v.footTop}</a></li>
            <li><a href="#how-it-works">{v.navHow}</a></li>
            <li><a href="#install">{v.navInstall}</a></li>
            <li><a href="#faq">{v.navFaq}</a></li>
          </ul>
        </div>

        <div class="footer-col">
          <h4>{v.footSecProj}</h4>
          <ul>
            <li><a href="https://github.com/SoaringLabs/RallyCall" target="_blank" rel="noreferrer">{v.footGhRepo}</a></li>
            <li><a href="https://github.com/SoaringLabs/RallyCall/releases" target="_blank" rel="noreferrer">{v.footGhRel}</a></li>
            <li><a href="https://github.com/SoaringLabs/RallyCall/issues" target="_blank" rel="noreferrer">{v.footGhIssues}</a></li>
            <li><a href="https://github.com/SoaringLabs/RallyCall/blob/main/LICENSE" target="_blank" rel="noreferrer">{v.footMit}</a></li>
          </ul>
        </div>
      </div>

      <div class="footer-bottom">
        <span>{v.footCopy}</span>
        <span class="footer-disclaimer">{v.footDisclaimer}</span>
      </div>
    </footer>
  );
}
