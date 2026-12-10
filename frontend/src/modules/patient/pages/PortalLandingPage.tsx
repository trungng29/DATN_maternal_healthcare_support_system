import { useCallback, useEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { useAuthSession } from '../../../app/AuthSessionProvider';
import { navigate } from '../../../app/navigation';
import { apiRequest } from '../../../services/api';
import { PublicPortalHeader } from '../../../shared/components/portal/PublicPortalHeader';
import { PublicPortalFooter } from '../../../shared/components/portal/PublicPortalFooter';
import { ChatbotLauncher } from '../components/chatbot/ChatbotLauncher';
import {
  buildLandingDocument,
  renderLandingDoctors,
  renderLandingSpecialties,
  type LandingData,
  type LandingResult,
} from '../components/landing/document';

const list = <T,>(raw: unknown): T[] => {
  const value = raw as { data?: unknown; items?: unknown } | null;
  const result = Array.isArray(raw) ? raw : (value?.data ?? value?.items);
  return Array.isArray(result) ? result : [];
};
// Use the existing public contracts, with a shared deadline and cancellation on unmount.
async function loadSpecialties(signal: AbortSignal) {
  try {
    const values = list<LandingData['specialties'][number]>(
      await apiRequest('/api/doctors/specialties', { signal }),
    );
    if (values.length) return values.filter((s) => s.slug && s.name);
  } catch (error) {
    if (signal.aborted) throw error;
  }
  return list<LandingData['specialties'][number]>(
    await apiRequest('/specialties', { signal }),
  ).filter((s) => s.slug && s.name);
}

async function loadDoctors(signal: AbortSignal) {
  return list<LandingData['doctors'][number]>(await apiRequest('/api/doctors', { signal }));
}

function useLandingData<T>(load: (signal: AbortSignal) => Promise<T[]>) {
  const [result, setResult] = useState<LandingResult<T>>(undefined);
  const [revision, setRevision] = useState(0);
  useEffect(() => {
    let active = true;
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), 12000);
    load(controller.signal)
      .then((data) => { if (active) setResult(data); })
      .catch(() => { if (active) setResult(null); })
      .finally(() => clearTimeout(timer));
    return () => {
      active = false;
      controller.abort();
      clearTimeout(timer);
    };
  }, [load, revision]);

  const retry = useCallback(() => {
    setResult(undefined);
    setRevision((value) => value + 1);
  }, []);
  return { result, retry };
}

export function PortalLandingPage() {
  const auth = useAuthSession();
  const frame = useRef<HTMLIFrameElement>(null);
  const shell = useRef<HTMLDivElement>(null);
  const header = useRef<HTMLDivElement>(null);
  const scrollCleanup = useRef<() => void>(() => {});
  const loadedDocument = useRef<Document | null>(null);
  const [html] = useState(() => buildLandingDocument());
  const [summary, setSummary] = useState<Element | null>(null);
  const [footer, setFooter] = useState<Element | null>(null);
  const { result: specialties, retry: retrySpecialties } = useLandingData(loadSpecialties);
  const { result: doctors, retry: retryDoctors } = useLandingData(loadDoctors);

  useEffect(() => {
    if (summary) renderLandingSpecialties(summary.ownerDocument, specialties);
  }, [summary, specialties]);
  useEffect(() => {
    if (summary) renderLandingDoctors(summary.ownerDocument, doctors);
  }, [summary, doctors]);

  const loaded = useCallback(() => {
    const doc = frame.current?.contentDocument;
    const frameWindow = frame.current?.contentWindow;
    const frameElement = frame.current;
    const shellElement = shell.current;
    const headerElement = header.current;
    if (!doc?.getElementById('hero') || doc === loadedDocument.current || !frameWindow || !frameElement || !shellElement || !headerElement) return;
    scrollCleanup.current();
    loadedDocument.current = doc;

    const syncFrameScroll = () => {
      if (Math.abs(frameWindow.scrollY - window.scrollY) > 1) {
        frameWindow.scrollTo({ top: window.scrollY, behavior: 'instant' });
      }
    };

    const syncLayout = () => {
      const headerHeight = headerElement.getBoundingClientRect().height;
      frameElement.style.top = `${headerHeight}px`;
      frameElement.style.height = `${Math.max(240, window.innerHeight - headerHeight)}px`;
      const documentHeight = Math.max(
        doc.documentElement.scrollHeight,
        doc.body?.scrollHeight ?? 0,
      );
      shellElement.style.minHeight = `${headerHeight + documentHeight}px`;
      syncFrameScroll();
    };
    const forwardWheel = (event: WheelEvent) => {
      event.preventDefault();
      event.stopImmediatePropagation();
      window.scrollBy({ left: event.deltaX, top: event.deltaY, behavior: 'instant' });
    };
    const syncOuterFromFrame = () => {
      if (Math.abs(window.scrollY - frameWindow.scrollY) > 1) {
        window.scrollTo({ top: frameWindow.scrollY, behavior: 'instant' });
      }
    };
    const resizeObserver = new ResizeObserver(syncLayout);
    resizeObserver.observe(doc.documentElement);
    if (doc.body) resizeObserver.observe(doc.body);
    resizeObserver.observe(headerElement);
    window.addEventListener('scroll', syncFrameScroll, { passive: true });
    window.addEventListener('resize', syncLayout);
    doc.addEventListener('wheel', forwardWheel, { passive: false });
    frameWindow.addEventListener('scroll', syncOuterFromFrame, { passive: true });
    syncLayout();
    setSummary(doc.getElementById('patient-summary'));
    setFooter(doc.getElementById('lienhe'));
    // Keep observers and cross-frame listeners scoped to this loaded document.
    scrollCleanup.current = () => {
      resizeObserver.disconnect();
      window.removeEventListener('scroll', syncFrameScroll);
      window.removeEventListener('resize', syncLayout);
      doc.removeEventListener('wheel', forwardWheel);
      frameWindow.removeEventListener('scroll', syncOuterFromFrame);
    };
  }, []);
  const connectFrame = useCallback((element: HTMLIFrameElement | null) => {
    if (!element) return;
    frame.current = element;
    element.addEventListener('landing:ready', loaded);
    loaded();
    return () => {
      element.removeEventListener('landing:ready', loaded);
      scrollCleanup.current();
      loadedDocument.current = null;
      frame.current = null;
    };
  }, [loaded]);
  const scrollHome = () => {
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };
  useEffect(() => {
    const doc = summary?.ownerDocument;
    if (!doc) return;
    // Pointer events inside an iframe do not reach the shared header's outside-click listeners.
    const notifyOutside = (event: Event) => {
      frame.current?.dispatchEvent(new Event(event.type, { bubbles: true }));
    };
    // Async React content can move the template's scroll-triggered sections.
    const refresh = () =>
      (
        doc.defaultView as
          (Window & { ScrollTrigger?: { refresh(): void } }) | null
      )?.ScrollTrigger?.refresh();
    const observer =
      typeof ResizeObserver !== 'undefined'
        ? new ResizeObserver(refresh)
        : null;
    observer?.observe(summary);
    const click = (event: MouseEvent) => {
      const target = event.target as Element;
      if (!target?.closest) return;
      const retry = target.closest<HTMLElement>('[data-landing-retry]')?.dataset.landingRetry;
      if (retry === 'specialties' || retry === 'doctors') {
        if (retry === 'specialties') retrySpecialties();
        else retryDoctors();
        return;
      }
      const link = target.closest('a');
      const href = link?.getAttribute('href');
      if (
        !href?.startsWith('/') ||
        href.startsWith('//') ||
        event.defaultPrevented ||
        event.button !== 0 ||
        event.ctrlKey ||
        event.metaKey ||
        event.shiftKey ||
        event.altKey
      )
        return;
      event.preventDefault();
      if (href === '/') {
        scrollHome();
        return;
      }
      navigate(
        href === '/dat-lich' && auth.status !== 'authenticated'
          ? '/dang-nhap?returnUrl=/dat-lich'
          : href,
      );
    };
    doc.addEventListener('click', click);
    doc.addEventListener('pointerdown', notifyOutside, true);
    doc.addEventListener('mousedown', notifyOutside, true);
    return () => {
      doc.removeEventListener('click', click);
      doc.removeEventListener('pointerdown', notifyOutside, true);
      doc.removeEventListener('mousedown', notifyOutside, true);
      observer?.disconnect();
    };
  }, [summary, auth.status, retrySpecialties, retryDoctors]);
  return (
    <div className="portal-landing-shell" ref={shell}>
      <div className="portal-landing-header-anchor" ref={header}>
        <PublicPortalHeader specialties={specialties === undefined ? null : specialties ?? []} onHomeClick={scrollHome} />
      </div>
      <iframe
        ref={connectFrame}
        className="portal-landing-frame"
        title="Cổng bệnh nhân Tâm An"
        srcDoc={html}
        onLoad={loaded}
      />
      {footer && createPortal(<PublicPortalFooter onHomeClick={scrollHome} />, footer)}
      <ChatbotLauncher />
    </div>
  );
}
