import { useEffect, useRef } from 'react';

/** Pexels / RDNE Stock project, video 6150142 (illustrative stock footage). */
export function PregnancyHeroVideo() {
  const video = useRef<HTMLVideoElement>(null);

  useEffect(() => {
    const element = video.current;
    if (!element || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    // Keep the poster available when the browser disallows autoplay.
    void element.play().catch(() => {});
  }, []);

  return (
    <figure className="pg-story-frame pg-hero-video-frame">
      <div className="pg-story-images">
        <video ref={video} muted loop playsInline preload="metadata"
          poster="/images/pregnancy-7055918.jpg" aria-hidden="true" tabIndex={-1}>
          <source src="/videos/pregnancy-guide-pexels-6150142.mp4" type="video/mp4" />
        </video>
      </div>
    </figure>
  );
}
