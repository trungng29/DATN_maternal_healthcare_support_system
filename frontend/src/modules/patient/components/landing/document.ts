import { specialtyImage } from '../../../../shared/components/portal/catalogImages';
import template from './template.html?raw';
import additions from './landing.css?raw';
import surfaceStyles from './landing-surfaces.css?raw';
import journeyStyles from './journey-ring.css?raw';
import journeyScript from './journey-ring.js?raw';
import footerStyles from '../../../../shared/components/portal/patient-footer.css?raw';
import gsapUrl from 'gsap/dist/gsap.min.js?url&no-inline';
import scrollTriggerUrl from 'gsap/dist/ScrollTrigger.min.js?url&no-inline';
import splitTextUrl from 'gsap/dist/SplitText.min.js?url&no-inline';
import drawSvgUrl from 'gsap/dist/DrawSVGPlugin.min.js?url&no-inline';

// Free Unsplash images used only when an API record has no image of its own.
// They depict care settings rather than purporting to be portraits of staff.
const stockCarePhotos = [
  'https://images.unsplash.com/photo-1631217868264-e5b90bb7e133?auto=format&fit=crop&w=1200&q=82',
  'https://images.unsplash.com/photo-1654931800911-7a9cfb3b7c17?auto=format&fit=crop&w=1200&q=82',
  'https://images.unsplash.com/photo-1632052999447-e542d08d4f7d?auto=format&fit=crop&w=1200&q=82',
  'https://images.unsplash.com/photo-1758691463331-2ac00e6f676f?auto=format&fit=crop&w=1200&q=82',
  'https://images.unsplash.com/photo-1758691461957-474a7686e388?auto=format&fit=crop&w=1200&q=82',
  'https://images.unsplash.com/photo-1758691462126-2ee47c8bf9e7?auto=format&fit=crop&w=1200&q=82',
] as const;

const stockPregnancyPhotos = [
  'https://images.unsplash.com/photo-1584515979956-d9f6e5d09982?auto=format&fit=crop&w=800&q=82',
  'https://images.unsplash.com/photo-1579684385127-1ef15d508118?auto=format&fit=crop&w=800&q=82',
  'https://images.unsplash.com/photo-1516549655169-df83a0774514?auto=format&fit=crop&w=800&q=82',
  'https://images.unsplash.com/photo-1666214280557-f1b5022eb634?auto=format&fit=crop&w=800&q=82',
  'https://images.unsplash.com/photo-1559839734-2b71ea197ec2?auto=format&fit=crop&w=800&q=82',
  'https://images.unsplash.com/photo-1519689680058-324335c77eba?auto=format&fit=crop&w=800&q=82',
] as const;

export interface LandingDoctor {
  id: string;
  profile?: {
    fullName?: string;
    biography?: string;
    professionalTitle?: string;
    practiceStartYear?: number;
    photoUrl?: string;
  };
  fullName?: string;
  specialties?: { name: string }[];
}
export interface LandingData {
  specialties: { code?: string; slug: string; name: string; description?: string | null }[];
  doctors: LandingDoctor[];
  errors: string[];
}
const esc = (s: unknown) =>
  String(s ?? '').replace(
    /[&<>"']/g,
    (c) =>
      ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[
        c
      ]!,
  );
const json = (v: unknown) => JSON.stringify(v).replace(/</g, '\\u003c');

// Pending sections have no data yet. A null result is a retryable failure.
export type LandingResult<T> = T[] | undefined | null;

export function renderLandingSpecialties(doc: Document, specialties: LandingResult<LandingData['specialties'][number]>) {
  const gallery = doc.getElementById('ag')!;
  const template = doc.querySelector<HTMLTemplateElement>('#landing-specialty-cards')!;
  gallery.classList.toggle('landing-empty', !specialties?.length);
  gallery.removeAttribute('data-enhanced');
  gallery.setAttribute('aria-busy', String(specialties === undefined));
  if (!specialties?.length) {
    gallery.innerHTML = specialties === undefined
      ? '<p role="status">Đang tải chuyên khoa…</p>'
      : specialties === null
        ? '<p role="status">Chưa tải được danh sách chuyên khoa. <button type="button" data-landing-retry="specialties">Thử lại</button></p>'
        : '<p>Chưa có chuyên khoa để hiển thị. <a href="/bac-si">Xem danh bạ</a></p>';
    return;
  }

  const cards = Array.from(template.content.children);
  gallery.replaceChildren(...specialties.map((specialty, index) => {
    const card = cards[index % cards.length].cloneNode(true) as HTMLElement;
    card.querySelector('h3')!.textContent = specialty.name;
    card.querySelector('small')!.textContent = specialty.description || 'Tìm hiểu chuyên khoa';
    const media = card.querySelector<HTMLElement>('.ag-m')!;
    const cover = specialtyImage(specialty.code) || '/images/pregnancy-7089337.jpg';
    media.style.backgroundImage = `url("${cover}"), url("/images/pregnancy-7089337.jpg")`;
    media.style.backgroundPosition = 'center';
    media.style.backgroundSize = 'cover';
    media.style.backgroundRepeat = 'no-repeat';
    card.setAttribute('aria-label', specialty.name);
    card.querySelector('.ag-t')!.insertAdjacentHTML(
      'beforeend', `<a class="live-link" href="/chuyen-khoa/${encodeURIComponent(specialty.slug)}">Xem chuyên khoa →</a>`,
    );
    return card;
  }));
  doc.dispatchEvent(new Event('landing:specialties'));
}

export function renderLandingDoctors(doc: Document, doctors: LandingResult<LandingDoctor>) {
  const row = doc.querySelector<HTMLElement>('#row')!;
  const fallback = doc.querySelector<HTMLElement>('.landing-doctor-fallback')!;
  row.hidden = !doctors?.length;
  fallback.hidden = false;
  fallback.setAttribute('aria-busy', String(doctors === undefined));
  if (!doctors?.length) {
    fallback.innerHTML = doctors === undefined
      ? '<p role="status">Đang tải danh sách bác sĩ…</p>'
      : doctors === null
        ? '<p role="status">Chưa tải được danh sách bác sĩ. <button type="button" data-landing-retry="doctors">Thử lại</button></p>'
        : '<p>Chưa có dữ liệu bác sĩ để hiển thị. <a href="/bac-si">Xem danh bạ</a></p>';
    return;
  }

  const profiles = doctors.map((doctor) => ({
    name: doctor.profile?.fullName || doctor.fullName || 'Bác sĩ',
    photo: doctor.profile?.photoUrl || '',
    y: doctor.profile?.practiceStartYear ? Math.max(0, new Date().getFullYear() - doctor.profile.practiceStartYear) : '',
    e: doctor.profile?.professionalTitle || '',
    b: doctor.profile?.biography || 'Thông tin đang được cập nhật.',
    s: doctor.specialties?.map((specialty) => specialty.name) || [],
    t: 'Xem khung giờ còn trống tại trang đặt lịch.',
  }));
  row.dataset.doctors = JSON.stringify(profiles.map((profile) => ({ ...profile, s: profile.s.map(esc), specialtyLabel: profile.s.join(', ') })));
  fallback.innerHTML = profiles.map((profile) =>
    `<article><h3>${esc(profile.name)}</h3><p>${esc(profile.s.join(', '))}</p><a href="/dat-lich">Đặt lịch khám →</a></article>`,
  ).join('');
  doc.dispatchEvent(new Event('landing:doctors'));
}

function refineHero(doc: Document) {
  const hero = doc.querySelector('#hero .vp')!;
  const video = hero.querySelector('video')!;
  // Pexels / MART PRODUCTION, video 7089369 (illustrative stock footage).
  video.innerHTML = '<source src="/videos/patient-home-pexels-7089369.mp4" type="video/mp4">';
  video.preload = 'metadata';

  const heading = hero.querySelector('h1')!;
  const actions = hero.querySelector('.vr')!;
  const intro = actions.querySelector('p')!;
  const booking = actions.querySelector('#vas')!;
  booking.setAttribute('href', '/dat-lich');
  booking.lastChild!.textContent = 'Đặt lịch khám';

  // On mobile, the original text and CTA wrapping determines the automatic
  // banner height. Keep that intrinsic sizing so the video has the same crop.
  const sizing = doc.createElement('div');
  sizing.className = 'landing-hero-sizing';
  sizing.setAttribute('inert', '');
  sizing.setAttribute('aria-hidden', 'true');
  const sizingActions = actions.cloneNode(true) as HTMLElement;
  sizingActions.querySelectorAll('a').forEach((link) => {
    link.removeAttribute('href');
    link.removeAttribute('id');
  });
  sizing.innerHTML = '<div class="vh"><div class="vl1"></div><div>tận tâm</div></div>';
  sizing.append(sizingActions);

  const content = doc.createElement('div');
  content.className = 'landing-hero-content';
  heading.className = 'landing-hero-heading';
  heading.innerHTML = `
    <span class="landing-hero-words">
      <span>Khám</span><span>Tư vấn</span><span>Chăm sóc</span>
    </span>
    <span class="landing-hero-tagline">tận tâm</span>`;
  intro.className = 'landing-hero-copy';
  intro.querySelector('br')?.replaceWith(' ');
  actions.className = 'landing-hero-actions';
  actions.querySelectorAll('a').forEach((link) => {
    link.className = 'landing-hero-action';
    link.querySelector('svg')?.setAttribute('aria-hidden', 'true');
  });
  booking.classList.add('landing-hero-action--primary');
  hero.append(sizing, content);
  content.append(heading, intro, actions);

  // Put playback after the CTAs in keyboard order.
  hero.insertAdjacentHTML('beforeend', `
    <button class="landing-video-toggle" type="button" aria-label="Phát video" data-paused="true">
      <svg aria-hidden="true" viewBox="0 0 22 22" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round">
        <path class="landing-video-play" d="M8 5.5 16.5 11 8 16.5Z"/>
        <path class="landing-video-pause" d="M8 5.5v11m6-11v11"/>
      </svg>
    </button>`);
  const videoControls = doc.createElement('script');
  videoControls.textContent = `(function () {
    const video = document.querySelector('#hero video');
    const toggle = document.querySelector('.landing-video-toggle');
    if (window.matchMedia?.('(prefers-reduced-motion: reduce)').matches) {
      video.removeAttribute('autoplay');
      video.pause();
    }
    function sync() {
      toggle.dataset.paused = String(video.paused);
      toggle.setAttribute('aria-label', video.paused ? 'Phát video' : 'Tạm dừng video');
    }
    video.addEventListener('play', sync);
    video.addEventListener('pause', sync);
    toggle.addEventListener('click', function () {
      if (video.paused) video.play().catch(sync);
      else video.pause();
    });
    sync();
  })();`;
  doc.body.append(videoControls);
}

export function buildLandingDocument(data?: LandingData) {
  const doc = new DOMParser().parseFromString(template, 'text/html');
  doc.documentElement.setAttribute('data-ready', '');
  doc.documentElement.setAttribute('data-animation-fallback', '');
  doc.querySelectorAll('script[src]').forEach((script) => script.remove());
  // Keep the shared font, with a visible fallback while its stylesheet loads.
  const fonts = doc.querySelector('link[rel="stylesheet"]');
  fonts?.setAttribute('media', 'print');
  fonts?.setAttribute('onload', "this.media='all'");
  const style = doc.createElement('style');
  // The landing iframe scales its root font with viewport width; the shared
  // footer must instead use the same root size as the surrounding application.
  const portalStyle = getComputedStyle(document.documentElement);
  const footerRem = Number.parseFloat(portalStyle.fontSize) || 16;
  const portalBackground = portalStyle.getPropertyValue('--portal-bg').trim();
  if (portalBackground) doc.documentElement.style.setProperty('--landing-paper', portalBackground);
  const landingFooterStyles = footerStyles.replace(
    /(-?(?:\d+(?:\.\d+)?|\.\d+))rem\b/g,
    (_, value: string) => `${Number(value) * footerRem}px`,
  );
  style.textContent = [
    additions,
    surfaceStyles,
    journeyStyles,
    landingFooterStyles,
    'html,body{scrollbar-width:none;-ms-overflow-style:none}::-webkit-scrollbar{display:none}',
    'main>section:not(#hero)>:not(.orn){width:min(calc(100% - 40px),1340px);max-width:1340px;margin-left:auto!important;margin-right:auto!important}',
    '#about .about-intro{width:min(calc(100% - 40px),1100px);max-width:1100px;margin:0 auto 2rem;text-align:left}#about .about-intro .abh{text-transform:none;font-size:46px;line-height:1.15;margin:0 0 1rem;max-width:none}#about .about-content-stack{display:grid!important;grid-template-columns:minmax(0,1fr) minmax(0,1fr);align-items:center;gap:clamp(1.5rem,4vw,4rem);width:min(calc(100% - 40px),1340px);max-width:1340px;margin:0 auto}#about .avis{width:100%;margin:0;padding-bottom:2rem}#about .am{aspect-ratio:5/4}#about .about-copy{min-width:0}#about .about-copy .p{width:100%;max-width:none!important;margin:0 0 1rem!important;font-size:clamp(1rem,1.15vw,1.2rem);line-height:1.65;color:#475569!important}#about>.atx{width:min(calc(100% - 40px),1340px);max-width:1340px;margin:2rem auto 0}#about>.atx .ag4{margin-top:0}#about .ac p{font-size:16px!important;color:#475569!important;line-height:1.6!important}@media(max-width:900px){#about .about-content-stack{grid-template-columns:minmax(0,1fr)}#about .avis{width:min(100%,700px);margin-inline:auto}#about .about-intro{width:min(calc(100% - 40px),800px)}}',
  ].join('\n');
  doc.head.append(style);
  const about = doc.querySelector<HTMLElement>('#about');
  const aboutText = about?.querySelector<HTMLElement>('.atx');
  const aboutLayout = about?.querySelector<HTMLElement>('.abw');
  const aboutHeading = aboutText?.querySelector<HTMLElement>('.abh');
  if (about && aboutText && aboutLayout && aboutHeading) {
    aboutText.querySelector('.pill2')?.remove();
    const intro = doc.createElement('div');
    intro.className = 'about-intro';
    intro.append(aboutHeading);
    const contentStack = doc.createElement('div');
    contentStack.className = 'about-content-stack';
    const aboutImage = aboutLayout.querySelector('.avis');
    const copy = doc.createElement('div');
    copy.className = 'about-copy';
    const aboutParagraphs = [
      'Tâm An mở cửa năm 2011 với một căn phòng nhỏ, hai bác sĩ và một niềm tin giản dị: người đến khám nên được lắng nghe trước khi được chẩn đoán. Những ngày đầu, chúng tôi chưa có nhiều thiết bị hay không gian rộng rãi, nhưng mỗi mẹ bầu bước vào đều được ngồi xuống, được hỏi han và được kể hết câu chuyện của mình.',
      'Hơn mười lăm năm sau, chúng tôi vẫn giữ nguyên tinh thần đó, chỉ là có thêm nhiều bác sĩ, nhiều thiết bị và nhiều gia đình tin tưởng hơn. Đội ngũ bác sĩ chuyên khoa cùng điều dưỡng tận tâm luôn sẵn sàng đồng hành với mẹ qua từng giai đoạn, từ chăm sóc thai kỳ, sinh nở đến theo dõi sức khỏe cho bé những năm đầu đời.',
      'Mỗi buổi khám đều dành đủ thời gian để bạn hỏi hết những điều còn băn khoăn. Kết quả được giải thích dễ hiểu, gần gũi, và kế hoạch chăm sóc được xây dựng cùng bạn, phù hợp với hoàn cảnh và mong muốn của riêng gia đình mình.',
      'Với chúng tôi, một buổi khám tốt không chỉ là có chẩn đoán chính xác, mà còn là khi bạn rời đi với cảm giác nhẹ lòng và biết rõ bước tiếp theo cần làm.',
    ];
    const existingParagraphs = Array.from(aboutText.querySelectorAll<HTMLElement>(':scope > .p'));
    aboutParagraphs.forEach((text, index) => {
      const paragraph = existingParagraphs[index] ?? doc.createElement('p');
      paragraph.className = 'p';
      paragraph.textContent = text;
      copy.append(paragraph);
    });
    if (aboutImage) contentStack.append(aboutImage);
    contentStack.append(copy);
    aboutLayout.replaceWith(intro, contentStack);
    contentStack.after(aboutText);
  }
  refineHero(doc);
  doc
    .querySelector('#hero')!
    .insertAdjacentHTML('afterend', '<div id="patient-summary"></div>');
  doc.querySelector('.vs')?.remove();
  const journeyEyebrow = doc.querySelector<HTMLElement>('#hk .eb');
  if (journeyEyebrow) {
    journeyEyebrow.textContent = 'HÀNH TRÌNH THĂM KHÁM';
    journeyEyebrow.removeAttribute('data-r');
    journeyEyebrow.remove();
  }
  doc.querySelector('#bs > .eb')?.remove();
  doc.querySelector('#bs #row + .p')?.remove();
  doc.querySelector('#bs .cap')?.insertAdjacentHTML(
    'beforeend',
    '<a class="doctor-list-link doctor-list-link--caption" href="/bac-si">Xem danh sách bác sĩ</a>',
  );
  doc.querySelector('#spec .p')!.textContent =
    'Khám phá các chuyên khoa và tìm hiểu dịch vụ chăm sóc phù hợp với bạn.';
  doc.querySelector('#bs')?.removeAttribute('data-theme-s');
  const gallery = doc.querySelector('#ag')!;
  const cards = doc.createElement('template');
  cards.id = 'landing-specialty-cards';
  cards.content.append(...gallery.children);
  gallery.after(cards);
  const fallbackDoctors = doc.createElement('div');
  fallbackDoctors.className = 'landing-doctor-fallback';
  doc.querySelector('#row')!.after(fallbackDoctors);
  renderLandingSpecialties(doc, data?.errors.includes('chuyên khoa') ? null : data?.specialties);
  renderLandingDoctors(doc, data?.errors.includes('bác sĩ') ? null : data?.doctors);
  doc.querySelector('#cylCta')!.setAttribute('href', '/dat-lich');
  doc.querySelectorAll<HTMLElement>('.journey-entries article').forEach((entry, index) => {
    entry.dataset.photo = stockPregnancyPhotos[index];
  });
  // Replace About section SVG illustrations with real photos.
  const aboutMain = doc.querySelector('#about .am')!;
  aboutMain.innerHTML = `<img loading="lazy" decoding="async" src="https://images.unsplash.com/photo-1519494026892-80bbd2d6fd0d?auto=format&fit=crop&w=900&q=80" alt="Quầy lễ tân phòng khám Tâm An" style="width:100%;height:100%;object-fit:cover;display:block">`;
  const aboutSub = doc.querySelector('#about .as')!;
  aboutSub.innerHTML = `<img loading="lazy" decoding="async" src="https://images.unsplash.com/photo-1538108149393-fbbd81895907?auto=format&fit=crop&w=600&q=80" alt="Khu chờ phòng khám" style="width:100%;height:100%;object-fit:cover;display:block">`;
  // The hero headline is animated by CSS. Other sections retain their original animations.
  for (const script of Array.from(doc.querySelectorAll('script:not([src])'))) {
    let code = script.textContent || '';
    if (!code.includes('function row(){')) continue;
    code = code
      .replace(/\/\* vela-style hero \*\/[\s\S]*?(?=\/\* statistics count up)/, '')
      .replace('heroInit();', '');
    code = code.replace(
      "var t=q(a.getAttribute('href'));",
      "var h=a.getAttribute('href');if(!h||h==='#')return;var t=q(h);",
    );
    code = code.replace(
      'gr=(r*(n-1))/(1-r),act=2,mq=',
      'gr=n===1?1:(r*(n-1))/(1-r),act=Math.min(2,n-1),mq=',
    );
    code = code.replace(
      /first=1;\r?\n function ms\(\)/,
      "first=1;if(!n||el.hasAttribute('data-enhanced'))return;el.setAttribute('data-enhanced','');\n function ms()",
    );
    code = code.replace(
      '!window.SplitText)',
      '!window.SplitText||!window.DrawSVGPlugin)',
    );
    code = code.replace(
      '{show();return}',
      "{H.setAttribute('data-animation-fallback','');show();return}",
    );
    code = code.replace(
      'function row(){',
      "function row(){var mount=q('#row'),doctors=JSON.parse(mount.dataset.doctors||'[]');if(!doctors.length||mount.hasAttribute('data-enhanced'))return;mount.setAttribute('data-enhanced','');document.querySelector('.landing-doctor-fallback').hidden=true;",
    );
    code = code.replace(
      /Dn=\[\[.*?\]\],N=6,G=12/,
      'Dn=doctors.map(function(d){return[d.name,d.specialtyLabel]}),N=doctors.length,G=12',
    );
    code = code.replace(
      /var DI=\[.*?\];/s,
      'var DI=doctors;',
    );
    code = code.replace("d.y+'+'", "d.y===''?'—':d.y+'+'");
    // Preserve carousel transforms; use the profile image first, then a clearly
    // decorative care-scene fallback when a record has no photo.
    code = code.replace(
      'el.insertBefore(c,el.firstChild);return c',
      () =>
        `var photo=doctors[i].photo,isProfile=!!photo;if(!photo)photo=${json(stockCarePhotos)}[i%${stockCarePhotos.length}];if(photo&&/^(https?:\\/\\/|\\/(?!\\/))/.test(photo)){var img=document.createElement('img');img.draggable=false;img.src=photo;img.alt=isProfile?d[0]:'Ảnh minh họa chăm sóc y tế';img.loading='lazy';img.decoding='async';img.referrerPolicy='no-referrer';img.onerror=function(){img.remove()};c.appendChild(img)}el.insertBefore(c,el.firstChild);return c`,
    );
    code = code.replace(
      'href="#lienhe">Liên hệ tư vấn</a></div>',
      'href="/dat-lich">Đặt lịch khám</a></div>',
    );
    code = code.replace(
      'el.appendChild(wr);',
      `wr.querySelector('.dri').insertAdjacentHTML('beforeend','<a class="doctor-list-link" href="/bac-si">Xem danh sách bác sĩ</a>');el.appendChild(wr);`,
    );
    code = code.replace(
      /wr\.querySelector\('\.dbk'\)\.addEventListener\('click',function\(e\)\{.*?\}\);/,
      "wr.querySelector('.dbk').addEventListener('click',function(){op=-1});",
    );
    code = code.replace(
      "p.addEventListener('click',function(){if(act",
      "p.addEventListener('click',function(e){if(e.target.closest('a'))return;if(act",
    );
    // The homepage no longer includes the testimonials section; keep its
    // shared initializer safe when the optional marquee mount is absent.
    code = code.replace('mt.innerHTML=h+h;', 'if(mt)mt.innerHTML=h+h;');
    code = code.replace('if(!reduce){var tw=gsap.to(mt,', 'if(!reduce&&mt){var tw=gsap.to(mt,');
    code = code
      .replaceAll('P[i][', 'P[i%P.length][')
      .replaceAll("+' / 06'", "+' / '+String(N).padStart(2,'0')")
      .replace("ScrollTrigger.create({trigger:el,start:'top bottom',end:'bottom top',onLeave:", "var rowVisible=false;ScrollTrigger.create({trigger:el,start:'top bottom',end:'bottom top',onToggle:function(trigger){rowVisible=trigger.isActive},onLeave:")
      .replace('gsap.ticker.add(function(t,d){d=', 'gsap.ticker.add(function(t,d){if(!rowVisible)return;d=')
      .replace("var hv=q('.vv');if(hv&&reduce){hv.removeAttribute('autoplay');hv.pause()}", '')
      .replace('function init(){statsCount();', "function init(){H.removeAttribute('data-animation-fallback');statsCount();")
      .replace(' row();', ` row();
 document.addEventListener('landing:specialties',function(){acc();ScrollTrigger.refresh()});
 document.addEventListener('landing:doctors',function(){row();ScrollTrigger.refresh()});
 ScrollTrigger.refresh();`);
    // Fetch the installed animation runtime after the first frame can paint.
    // Ordered dynamic scripts register in the iframe's own window.
    script.textContent = `(function () {
      function start() { ${code} }
      requestAnimationFrame(function () { requestAnimationFrame(function () {
        Promise.all(${json([gsapUrl, scrollTriggerUrl, splitTextUrl, drawSvgUrl])}.map(function (src) {
          return new Promise(function (resolve) {
            var script = document.createElement('script');
            script.async = false;
            script.onload = script.onerror = resolve;
            script.src = src;
            document.head.appendChild(script);
          });
        })).then(start);
      }); });
    })();`;
  }
  // Omit sections that are not shown on the public homepage.
  for (const sectionId of ['dv', 'why', 'ts', 'fb', 'faq']) {
    doc.getElementById(sectionId)?.remove();
  }
  if (doc.getElementById('cyl')) {
    const journey = doc.createElement('script');
    journey.textContent = journeyScript;
    doc.body.append(journey);
  }
  const journeySection = doc.getElementById('hk');
  const specialtiesSection = doc.getElementById('spec');
  if (journeySection && specialtiesSection) {
    specialtiesSection.before(journeySection);
  }
  const ready = doc.createElement('script');
  ready.textContent = "window.frameElement?.dispatchEvent(new Event('landing:ready'));";
  doc.body.append(ready);
  return '<!DOCTYPE html>\n' + doc.documentElement.outerHTML;
}
