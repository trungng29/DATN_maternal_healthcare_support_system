import { describe, expect, it } from 'vitest';
import { specialtyImage } from '../../../../shared/components/portal/catalogImages';
import template from './template.html?raw';
import { buildLandingDocument, type LandingData } from './document';

const parse = (html: string) =>
  new DOMParser().parseFromString(html, 'text/html');
const fixture = (count: number): LandingData => ({
  specialties: Array.from({ length: count }, (_, i) => ({
    slug: `specialty-${i}`,
    name: `Chuyên khoa ${i}`,
  })),
  doctors: Array.from({ length: count }, (_, i) => ({
    id: `doctor-${i}`,
    profile: { fullName: `Bác sĩ ${i}`, photoUrl: '/doctor.jpg' },
    specialties: [{ name: 'Sản khoa' }],
  })),
  errors: [],
});

describe('patient landing document adapter', () => {
  it.each([0, 1, 3, 8])(
    'supports %i live doctors and specialties without invalid scripts',
    (count) => {
      const doc = parse(buildLandingDocument(fixture(count)));
      expect(doc.querySelectorAll('#ag .ag-p')).toHaveLength(count);
      const scripts = Array.from(
        doc.querySelectorAll('script:not([src])'),
        (s) => s.textContent!,
      );
      scripts.forEach((code) => expect(() => new Function(code)).not.toThrow());
      const doctors = JSON.parse(doc.querySelector<HTMLElement>('#row')!.dataset.doctors || '[]');
      expect(doctors).toHaveLength(count);
      expect(scripts.join('')).not.toContain('BS. Nguyễn Lan Anh');
      expect(scripts.join('')).not.toContain("+' / 06'");
      expect(
        doc.querySelectorAll('.landing-doctor-fallback article'),
      ).toHaveLength(count);
    },
  );

  it('keeps the original template CSS and tween timings outside the hero headline', () => {
    const original = parse(template);
    const doc = parse(buildLandingDocument(fixture(5)));
    expect(doc.querySelector('style')!.textContent).toBe(
      original.querySelector('style')!.textContent,
    );
    expect(doc.querySelectorAll('script[src]')).toHaveLength(0);
    expect(doc.documentElement.hasAttribute('data-ready')).toBe(true);
    expect(doc.querySelector('link[rel="stylesheet"]')?.getAttribute('media')).toBe('print');
    const timings = (d: Document) =>
      Array.from(d.querySelectorAll('script:not([src])'), (s) => s.textContent)
        .join('')
        .replace(/\/\* vela-style hero \*\/[\s\S]*?(?=\/\* statistics count up)/, '')
        .match(/(?:duration|delay|stagger|ease|lerp):[^,}\n]+/g);
    expect(timings(doc)).toEqual(timings(original));
  });

  it('renders only the requested headlines while preserving the hero video and destinations', () => {
    const doc = parse(buildLandingDocument(fixture(1)));
    const hero = doc.querySelector('#hero')!;
    const video = hero.querySelector('video')!;
    expect(video.querySelector('source')?.getAttribute('src')).toBe(
      '/videos/patient-home-pexels-7089369.mp4',
    );
    expect(video.getAttribute('poster')).toBe('/images/pregnancy-7089337.jpg');
    expect(video.getAttribute('preload')).toBe('metadata');
    for (const attribute of ['autoplay', 'muted', 'loop', 'playsinline']) {
      expect(video.hasAttribute(attribute)).toBe(true);
    }
    expect(
      Array.from(
        hero.querySelectorAll('h1 .landing-hero-words > span'),
        (word) => word.textContent,
      ),
    ).toEqual(['Khám', 'Tư vấn', 'Chăm sóc']);
    expect(hero.querySelector('h1 .landing-hero-tagline')?.textContent).toBe('tận tâm');
    expect(hero.querySelector('h1 img, h1 svg, #vic')).toBeNull();
    expect(hero.querySelector('.landing-hero-sizing[inert] a[href]')).toBeNull();
    expect(hero.querySelector('.landing-hero-actions a[href^="tel:"]')?.getAttribute('href')).toBe(
      'tel:0900000000',
    );
    expect(Array.from(doc.scripts, (script) => script.textContent).join('')).not.toContain('heroInit');
  });

  it('routes booking and catalogs to existing pages, with a recoverable error state', () => {
    const data = fixture(2);
    data.errors = ['bác sĩ'];
    const doc = parse(buildLandingDocument(data));
    const ready = parse(buildLandingDocument(fixture(2)));
    expect(doc.querySelector('#vas')?.getAttribute('href')).toBe('/dat-lich');
    expect(ready.querySelector('.landing-doctor-fallback a')?.getAttribute('href')).toBe('/dat-lich');
    expect(doc.querySelector('#ag a')?.getAttribute('href')).toBe(
      '/chuyen-khoa/specialty-0',
    );
    expect(doc.querySelector('#bs a[href="/bac-si"]')?.textContent).toContain('Xem danh sách bác sĩ');
    expect(doc.querySelector('#dv, #why, #ts, #fb')).toBeNull();
    expect(Array.from(doc.scripts, script => script.textContent).join('')).not.toContain("document.querySelector('#cyl')");
    expect(doc.querySelector('[data-landing-retry="doctors"]')).not.toBeNull();
    expect(doc.querySelector('body > nav')).toBeNull();
    expect(doc.querySelector('#patient-summary')).not.toBeNull();
    expect(doc.querySelector('#patient-summary [data-count-to]')).toBeNull();
    expect(doc.querySelector('.ag-m')?.getAttribute('style')).toContain(
      '/images/pregnancy-7089337.jpg',
    );
    expect(doc.body.textContent).not.toContain(
      'Số liệu và nội dung giới thiệu minh họa cho đồ án.',
    );
  });

  it('chooses each specialty image by its API code independently of order', () => {
    const data = fixture(2);
    data.specialties[0].code = 'POSTPARTUM_CARE';
    data.specialties[1].code = 'OBSTETRICS';
    const imageStyles = (input: LandingData) =>
      Array.from(parse(buildLandingDocument(input)).querySelectorAll('.ag-m'), image =>
        image.getAttribute('style'),
      );
    const original = imageStyles(data);
    expect(original[0]).toContain(specialtyImage('POSTPARTUM_CARE'));
    expect(original[1]).toContain(specialtyImage('OBSTETRICS'));
    expect(imageStyles({ ...data, specialties: [...data.specialties].reverse() }))
      .toEqual([...original].reverse());
  });

  it('treats API text as data even with HTML, script terminators or replacement tokens', () => {
    const data = fixture(1);
    const hostile = '</script><img src=x onerror=alert(1)> $&';
    data.doctors[0].profile!.fullName = hostile;
    data.doctors[0].specialties![0].name = hostile;
    data.specialties[0].name = hostile;
    const doc = parse(buildLandingDocument(data));
    expect(doc.querySelector('#ag h3')?.textContent).toBe(hostile);
    expect(doc.querySelector('.landing-doctor-fallback h3')?.textContent).toBe(hostile);
    expect(doc.querySelectorAll('[onerror]')).toHaveLength(0);
    expect(doc.querySelectorAll('script')).toHaveLength(
      parse(buildLandingDocument(fixture(1))).querySelectorAll('script').length,
    );
    Array.from(doc.querySelectorAll('script:not([src])')).forEach((s) =>
      expect(() => new Function(s.textContent!)).not.toThrow(),
    );
  });
});
