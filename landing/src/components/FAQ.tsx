import type { PageProps } from '../content.ts';

export function FAQ({ v }: PageProps) {
  return (
    <section class="band band-light" id="faq">
      <div class="container">
        <div class="sec-head">
          <div>
            <div class="sec-kicker">{v.faqKicker}</div>
            <h2 class="sec-title">{v.faqTitle}</h2>
          </div>
        </div>

        <div class="faq-grid" id="faq-list">
          {v.faqs.map((item, i) => (
            <article class={i === 0 ? 'faq-item open' : 'faq-item'}>
              <button class="faq-btn" type="button" data-faq={i} aria-expanded={i === 0}>
                <span>{item.q}</span>
                <span class="faq-plus" aria-hidden="true"><span class="faq-plus-glyph">+</span></span>
              </button>
              <div class="faq-panel">{item.a}</div>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}
