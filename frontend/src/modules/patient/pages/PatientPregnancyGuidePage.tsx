import React, { useState, useMemo, useRef, useEffect } from 'react';
import { gsap } from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import Lenis from 'lenis';
import 'lenis/dist/lenis.css';
import AnimatedContent from '../components/AnimatedContent';
import { AppLink } from '../../../app/navigation';
import { PublicPortalHeader } from '../../../shared/components/portal/PublicPortalHeader';
import { PublicPortalFooter } from '../../../shared/components/portal/PublicPortalFooter';
import { ChatbotLauncher } from '../components/chatbot/ChatbotLauncher';
import { PregnancyWeekNavigator } from '../components/PregnancyWeekNavigator';
import { PregnancyStoryFrame } from '../components/PregnancyStoryFrame';
import { PregnancyHeroVideo } from '../components/PregnancyHeroVideo';
import '../../../styles/pregnancy-guide.css';
import '../../../styles/pregnancy-guide-redesign.css';

// --- ICONS Y KHOA NỘI BỘ (SVG CHUẨN) ---
function StethoscopeIcon() {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d="M4.5 3v5a7.5 7.5 0 0 0 15 0V3" />
      <path d="M6 3h-3" />
      <path d="M21 3h-3" />
      <path d="M12 10.5V17a4 4 0 0 1-8 0v-2" />
      <circle cx="20" cy="10" r="2" />
    </svg>
  );
}

function BabyIcon() {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d="M9 12h.01" />
      <path d="M15 12h.01" />
      <path d="M10 16c.5.5 1.5 1 2 1s1.5-.5 2-1" />
      <path d="M19 6.3a9 9 0 0 1 1.8 3.9 2 2 0 0 1 0 3.6 9 9 0 0 1-17.6 0 2 2 0 0 1 0-3.6A9 9 0 0 1 12 3c2 0 3.5 1.1 3.5 2.5s-.9 2.5-2 2.5c-.8 0-1.5-.4-1.5-1" />
    </svg>
  );
}

function HeartPulseIcon() {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z" />
      <path d="M3.22 12H9.5l.5-1 2 4.5 2-7 1.5 3.5h4.28" />
    </svg>
  );
}

function CheckListIcon() {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d="m9 11 3 3L22 4" />
      <path d="M21 12v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11" />
    </svg>
  );
}

function CalendarCheckIcon() {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <rect x="3" y="4" width="18" height="18" rx="2" ry="2" />
      <line x1="16" y1="2" x2="16" y2="6" />
      <line x1="8" y1="2" x2="8" y2="6" />
      <line x1="3" y1="10" x2="21" y2="10" />
      <path d="m9 16 2 2 4-4" />
    </svg>
  );
}

function AlertTriangleIcon() {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d="m21.73 18-8-14a2 2 0 0 0-3.48 0l-8 14A2 2 0 0 0 4 21h16a2 2 0 0 0 1.73-3Z" />
      <line x1="12" y1="9" x2="12" y2="13" />
      <line x1="12" y1="17" x2="12.01" y2="17" />
    </svg>
  );
}

function PhoneCallIcon() {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6 19.79 19.79 0 0 1-3.07-8.67A2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72 12.84 12.84 0 0 0 .7 2.81 2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45 12.84 12.84 0 0 0 2.81.7A2 2 0 0 1 22 16.92z" />
    </svg>
  );
}

function ChevronDownIcon({ className }: { className?: string }) {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      className={className}
      aria-hidden="true"
    >
      <polyline points="6 9 12 15 18 9" />
    </svg>
  );
}

function SparkleIcon({ className }: { className?: string }) {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="currentColor"
      className={className}
      aria-hidden="true"
    >
      <path d="M12 0l2.6 8.4L23 11l-8.4 2.6L12 22l-2.6-8.4L1 11l8.4-2.6z" />
    </svg>
  );
}

function LeafIcon({ className }: { className?: string }) {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      className={className}
      aria-hidden="true"
    >
      <path d="M11 20A7 7 0 0 1 9.8 6.1C15.5 5 17 4.48 19 2c1 2 2 4.18 2 8 0 5.5-4.78 10-10 10Z" />
      <path d="M2 21c0-3 1.85-5.36 5.08-6C9.5 14.52 12 13 13 12" />
    </svg>
  );
}

function ActivityIcon({ className }: { className?: string }) {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      className={className}
      aria-hidden="true"
    >
      <polyline points="22 12 18 12 15 21 9 3 6 12 2 12" />
    </svg>
  );
}

function HeartHandIcon({ className }: { className?: string }) {
  return (
    <svg
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      className={className}
      aria-hidden="true"
    >
      <path d="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z" />
      <path d="M12 5v14" />
      <path d="M5 12h14" />
    </svg>
  );
}

// --- DỮ LIỆU HỎI ĐÁP (A10) ---
const FAQ_ITEMS = [
  {
    q: 'Tra cứu thông tin theo tuần thai như thế nào?',
    a: 'Ở mục “Mẹ đang ở tuần thai nào?”, kéo thanh thời gian đến tuần thai hiện tại của mẹ. Khung bên dưới sẽ cập nhật theo tam cá nguyệt tương ứng để mẹ xem bé đang phát triển ra sao, cơ thể mẹ có những thay đổi gì và nên chuẩn bị những việc nào. Mẹ cũng có thể chọn một mốc tam cá nguyệt để đọc lại giai đoạn trước hoặc xem trước giai đoạn tiếp theo.',
  },
  {
    q: 'Chưa biết mình đang ở tuần thai nào thì đọc từ đâu?',
    a: 'Mẹ có thể bắt đầu từ phần Tam cá nguyệt 1 rồi đọc tiếp hai giai đoạn sau để hình dung hành trình thai kỳ. Khi biết số tuần thai ghi trong sổ khám hoặc được bác sĩ xác nhận, mẹ quay lại thanh thời gian để xem đúng giai đoạn của mình. Việc chọn tuần trên cẩm nang chỉ phục vụ tra cứu và không làm thay đổi hồ sơ của mẹ.',
  },
  {
    q: 'Xem hướng dẫn ăn uống và vận động ở đâu?',
    a: 'Trong phần Chăm sóc sức khỏe toàn diện, thẻ Dinh dưỡng & Vi chất trình bày các nhóm thực phẩm, vi chất và cách giữ an toàn khi ăn uống. Thẻ Vận động & Sinh hoạt tập trung vào việc vận động và những thói quen hằng ngày. Cùng phần đó có hai thẻ riêng về các khó chịu thường gặp và sức khỏe tinh thần để mẹ dễ tìm đúng chủ đề đang quan tâm.',
  },
  {
    q: 'Cần chuẩn bị gì trước khi đi sinh?',
    a: 'Trong mục Chuẩn bị sinh và chăm sóc sau sinh, mẹ có thể xem những giấy tờ, đồ dùng cần mang và các điều nên trao đổi với bác sĩ về kế hoạch sinh. Mẹ có thể soạn trước sổ khám thai, kết quả xét nghiệm, giấy tờ tùy thân và bảo hiểm nếu có. Với đồ dùng cho mẹ và bé, hãy hỏi nơi dự sinh để biết họ đã chuẩn bị sẵn gì và mẹ cần mang thêm gì.',
  },
  {
    q: 'Tìm hướng dẫn khi có dấu hiệu bất thường ở đâu?',
    a: 'Mục Dấu hiệu cần đi khám ngay nằm sau phần chuẩn bị sinh. Nội dung được chia thành hai nhóm để mẹ dễ nhận ra trường hợp nào cần gọi cấp cứu hoặc đến cơ sở cấp cứu, và trường hợp nào cần liên hệ bác sĩ ngay. Số tổng đài nằm bên dưới hai nhóm. Khi đang đọc phần khác của cẩm nang, mẹ cũng có thể tìm mục cảnh báo từ thanh ở cuối màn hình.',
  },
];

export const PatientPregnancyGuidePage: React.FC = () => {
  // Trạng thái bộ chọn tuần thai (1 - 40)
  const [selectedWeek, setSelectedWeek] = useState<number>(12);
  const [footerVisible, setFooterVisible] = useState(false);
  useEffect(() => {
    const footer = document.querySelector<HTMLElement>('.pregnancy-guide-page .ta-footer');
    if (!footer || !window.IntersectionObserver) return;
    const observer = new IntersectionObserver(([entry]) => setFooterVisible(entry.isIntersecting));
    observer.observe(footer);
    return () => observer.disconnect();
  }, []);
  const guide = useRef<HTMLElement>(null);
  const lenisRef = useRef<Lenis | null>(null);
  useEffect(() => {
    const motion = window.matchMedia('(prefers-reduced-motion: reduce)');
    let lenis: Lenis | null = null;
    const configure = () => {
      lenis?.destroy();
      lenis = null;
      lenisRef.current = null;
      if (motion.matches) return;
      lenis = new Lenis({ autoRaf: true, anchors: true, lerp: 0.1 });
      lenis.on('scroll', ScrollTrigger.update);
      lenisRef.current = lenis;
    };
    configure();
    motion.addEventListener('change', configure);
    return () => {
      motion.removeEventListener('change', configure);
      lenis?.destroy();
      lenisRef.current = null;
    };
  }, []);
  useEffect(() => {
    const root = document.querySelector<HTMLElement>('.pg-guide-content');
    if (!root || window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    gsap.registerPlugin(ScrollTrigger);
    const selector = [
      '.pg-week-journey', '.pg-week-journey-top', '.pg-week-journey-range',
      '.pg-week-journey-heading', '.pg-week-journey-subtitle', '.pg-week-journey-columns article',
      '.pg-week-journey-milestones', '.pg-week-journey-note',
      '.pg-story-frame figcaption', '.pg-photo-story .pg-story-images',
      '.pg-chapter-card', '.pg-chapter-header', '.pg-quad-cell',
      '.pg-section-title-wrap', '.pg-tabs-nav', '.pg-tab-title', '.pg-tab-lead', '.pg-topic-box',
      '.pg-discomfort-card', '.pg-emergency-box', '.pg-emergency-head', '.pg-emergency-intro',
      '.pg-tier-card', '.pg-emergency-hotline-bar', '.pg-birth-card',
      '.pg-faq-item'
    ].join(', ');
    const observed = new WeakSet<Element>();
    const animations: gsap.core.Tween[] = [];
    const attach = () => {
      root.querySelectorAll<HTMLElement>(selector).forEach(element => {
        if (observed.has(element)) return;
        observed.add(element);
        const isPhotoContainer = element.classList.contains('pg-week-journey') || element.classList.contains('pg-story-images');
        const tween = gsap.fromTo(element,
          { opacity: 0, y: isPhotoContainer ? 0 : 24 },
          {
            opacity: 1, y: 0, duration: 0.8, ease: 'power3.out',
            clearProps: 'opacity,transform',
            scrollTrigger: { trigger: element, start: 'top 90%', once: true },
          });
        animations.push(tween);
      });
      ScrollTrigger.refresh();
    };
    attach();
    const changes = new MutationObserver(attach);
    changes.observe(root, { childList: true, subtree: true });
    const revealFocus = (event: FocusEvent) => {
      const target = event.target as HTMLElement;
      animations.forEach(animation => {
        if (animation.targets().some(element => element instanceof Element && element.contains(target))) animation.progress(1);
      });
    };
    root.addEventListener('focusin', revealFocus);
    return () => {
      changes.disconnect();
      root.removeEventListener('focusin', revealFocus);
      animations.forEach(animation => { animation.scrollTrigger?.kill(); animation.revert(); });
    };
  }, []);
  useEffect(() => {
    const header = document.querySelector<HTMLElement>('.public-portal-header');
    const root = guide.current;
    if (!header || !root) return;
    const update = () => root.style.setProperty('--pg-header-height', `${header.getBoundingClientRect().height}px`);
    update();
    const observer = new ResizeObserver(update);
    observer.observe(header);
    return () => observer.disconnect();
  }, []);
  // Trạng thái tab chủ đề chung (dinh-duong | van-dong | kho-chiu | tinh-than)
  const [activeTopicTab, setActiveTopicTab] = useState<
    'dinh-duong' | 'van-dong' | 'kho-chiu' | 'tinh-than'
  >('dinh-duong');
  // Trạng thái accordion FAQ (mở câu nào)
  const [openFaqIndex, setOpenFaqIndex] = useState<number | null>(null);

  // Xác định tam cá nguyệt hiện tại dựa trên tuần thai mẹ chọn
  const currentTrimester = useMemo(() => {
    if (selectedWeek <= 13) return 1;
    if (selectedWeek <= 27) return 2;
    return 3;
  }, [selectedWeek]);

  // Cuộn mượt đến section
  const scrollToSection = (id: string) => {
    const el = document.getElementById(id);
    if (el) {
      if (lenisRef.current) lenisRef.current.scrollTo(el);
      else el.scrollIntoView({ behavior: 'instant' });
    }
  };

  const toggleFaq = (index: number) => {
    setOpenFaqIndex((prev) => (prev === index ? null : index));
  };

  return (
    <div className="pregnancy-guide-page">
      <PublicPortalHeader />
      <main><section ref={guide} className="pg-guide-content" aria-label="Cẩm nang thai kỳ">

      <div className="pg-photo-story">
        <header className="pg-story-intro portal-container">
          <AnimatedContent className="pg-intro-copy" distance={30} duration={0.8} stagger={0.08} trigger="mount">
            <h1>Đồng hành cùng mẹ <span className="pg-intro-ending">qua <em>từng tuần thai.</em></span></h1>
            <p className="pg-intro-deck">Từ lần đầu thấy con qua ảnh siêu âm đến lúc xếp túi đồ đi sinh, mỗi tuần lại có một điều mới để mẹ tìm hiểu.</p>
            <p className="pg-intro-lead">Chọn tuần thai hiện tại để theo dõi những thay đổi của mẹ và bé, xem lịch khám và biết nên chuẩn bị gì cho chặng tiếp theo.</p>
            <div className="pg-intro-actions">
              <a className="pg-btn pg-btn-primary" href="#pregnancy-weeks">Tra cứu tuần thai <span aria-hidden="true">↓</span></a>
              <AppLink className="pg-btn" href="/dat-lich">Đặt lịch khám thai</AppLink>
            </div>
          </AnimatedContent>
          <PregnancyHeroVideo />
        </header>
        <div className="portal-container" id="pregnancy-weeks">
          <PregnancyWeekNavigator week={selectedWeek} onWeekChange={setSelectedWeek} />
        </div>

      <div className="portal-container">
        {/* ====================================================================
            A2. BA GIAI ĐOẠN CỦA THAI KỲ (CHƯƠNG 1, 2, 3)
            ==================================================================== */}
        <div role="region"
          className="pg-section"
          aria-label="Ba giai đoạn phát triển thai kỳ"
        >
          <div className="pg-chapter-container">
            {/* CHƯƠNG 1: TAM CÁ NGUYỆT 1 */}
            <div className="pg-photo-chapter" id="chapter-t1">
              <div className="pg-photo-margin"><PregnancyStoryFrame trimester={1} /></div>
            <article
              className={`pg-chapter-card t1 ${currentTrimester === 1 ? 'highlighted' : ''}`}
            >
              <div className="pg-chapter-header">
                <div className="pg-arch-badge t1">
                  <span className="pg-arch-label">TCN</span>
                  <span className="pg-arch-num">01</span>
                </div>
                <div className="pg-chapter-title-group">
                  <div className="pg-eyebrow-tag">
                    <SparkleIcon />
                    GIAI ĐOẠN ĐẦU TIÊN
                  </div>
                  <h2>Tam cá nguyệt 1</h2>
                  <div className="pg-gold-rule" />
                  <span className="pg-approx-pill">khoảng tuần 1–13 · 3 tháng đầu thai kỳ</span>
                </div>
              </div>

              <div className="pg-quad-grid">
                <div className="pg-quad-cell t1">
                  <div className="pg-quad-cell-header">
                    <BabyIcon />
                    <span>Con đang phát triển</span>
                  </div>
                  <p>
                    Đây là giai đoạn phôi thai làm tổ và các cơ quan chính bắt
                    đầu hình thành. Tim bắt đầu hoạt động và thường có thể thấy
                    trên siêu âm sớm. Vì các cơ quan đang hình thành, giai đoạn
                    này nhạy cảm với thuốc, rượu bia, thuốc lá và một số nhiễm
                    trùng.
                  </p>
                </div>

                <div className="pg-quad-cell t1">
                  <div className="pg-quad-cell-header">
                    <HeartPulseIcon />
                    <span>Mẹ có thể cảm thấy</span>
                  </div>
                  <p>
                    Trễ kinh, mệt, buồn nôn hoặc nôn, ngực căng, đi tiểu nhiều
                    hơn. Không phải mẹ nào cũng có đủ các dấu hiệu này và mức độ
                    rất khác nhau giữa các mẹ.
                  </p>
                </div>

                <div className="pg-quad-cell t1">
                  <div className="pg-quad-cell-header">
                    <CheckListIcon />
                    <span>Mẹ nên làm</span>
                  </div>
                  <ul>
                    <li>
                      Đi khám để xác nhận thai nằm trong tử cung và xác định
                      tuổi thai.
                    </li>
                    <li>
                      <strong>Bổ sung axit folic 400 µg mỗi ngày</strong>, ngay
                      từ khi dự định có thai đến hết tuần 12 (xem mục Dinh
                      dưỡng).
                    </li>
                    <li>Ngừng rượu bia và thuốc lá tuyệt đối.</li>
                    <li>
                      Báo bác sĩ mọi loại thuốc, thực phẩm chức năng, thảo dược
                      đang dùng, cùng các bệnh nền như tiểu đường, huyết áp,
                      tuyến giáp, động kinh.
                    </li>
                  </ul>
                </div>

                <div className="pg-quad-cell t1">
                  <div className="pg-quad-cell-header">
                    <CalendarCheckIcon />
                    <span>Mốc khám trọng tâm</span>
                  </div>
                  <p>
                    Khám thai đầu tiên, siêu âm, xét nghiệm nền, sàng lọc sớm
                    nếu mẹ chọn (xem phần Lịch khám bên dưới).
                  </p>
                  <span className="pg-cell-tag">
                    Khoảng tuần 5–8 &amp; Tuần 11–13
                  </span>
                </div>
              </div>
            </article>
            </div>

            {/* CHƯƠNG 2: TAM CÁ NGUYỆT 2 */}
            <div className="pg-photo-chapter" id="chapter-t2">
              <div className="pg-photo-margin"><PregnancyStoryFrame trimester={2} /></div>
            <article
              className={`pg-chapter-card t2 ${currentTrimester === 2 ? 'highlighted' : ''}`}
            >
              <div className="pg-chapter-header">
                <div className="pg-arch-badge t2">
                  <span className="pg-arch-label">TCN</span>
                  <span className="pg-arch-num">02</span>
                </div>
                <div className="pg-chapter-title-group">
                  <div className="pg-eyebrow-tag">
                    <SparkleIcon />
                    GIAI ĐOẠN PHÁT TRIỂN
                  </div>
                  <h2>Tam cá nguyệt 2</h2>
                  <div className="pg-gold-rule" />
                  <span className="pg-approx-pill">khoảng tuần 14–27 · 3 tháng giữa thai kỳ</span>
                </div>
              </div>

              <div className="pg-quad-grid">
                <div className="pg-quad-cell t2">
                  <div className="pg-quad-cell-header">
                    <BabyIcon />
                    <span>Con đang phát triển</span>
                  </div>
                  <p>
                    Thai nhi lớn lên rõ rệt và các cơ quan tiếp tục hoàn thiện.
                    Thai đủ lớn để bác sĩ quan sát chi tiết hình thái trên siêu
                    âm.
                  </p>
                </div>

                <div className="pg-quad-cell t2">
                  <div className="pg-quad-cell-header">
                    <HeartPulseIcon />
                    <span>Mẹ có thể cảm thấy</span>
                  </div>
                  <p>
                    Nhiều mẹ thấy khỏe hơn và bớt buồn nôn. Bụng lộ rõ dần. Mẹ
                    có thể bắt đầu cảm nhận cử động thai. Thời điểm cảm nhận lần
                    đầu khác nhau giữa các mẹ; nếu băn khoăn, mẹ hỏi bác sĩ ở
                    lần khám kế tiếp.
                  </p>
                </div>

                <div className="pg-quad-cell t2">
                  <div className="pg-quad-cell-header">
                    <CheckListIcon />
                    <span>Mẹ nên làm</span>
                  </div>
                  <ul>
                    <li>Duy trì lịch khám thai đều đặn theo hẹn của bác sĩ.</li>
                    <li>
                      Ăn đủ các nhóm chất, vận động nhẹ nếu bác sĩ cho phép.
                    </li>
                    <li>
                      Chuẩn bị cho xét nghiệm sàng lọc đường huyết thai kỳ.
                    </li>
                    <li>
                      Tìm hiểu lớp tiền sản.
                    </li>
                  </ul>
                </div>

                <div className="pg-quad-cell t2">
                  <div className="pg-quad-cell-header">
                    <CalendarCheckIcon />
                    <span>Mốc khám trọng tâm</span>
                  </div>
                  <p>
                    Siêu âm hình thái thai nhi chi tiết, sàng lọc đái tháo đường
                    thai kỳ.
                  </p>
                  <span className="pg-cell-tag">
                    Khoảng tuần 18–22 &amp; Tuần 24–28
                  </span>
                </div>
              </div>
            </article>
            </div>

            {/* CHƯƠNG 3: TAM CÁ NGUYỆT 3 */}
            <div className="pg-photo-chapter" id="chapter-t3">
              <div className="pg-photo-margin"><PregnancyStoryFrame trimester={3} /></div>
            <article
              className={`pg-chapter-card t3 ${currentTrimester === 3 ? 'highlighted' : ''}`}
            >
              <div className="pg-chapter-header">
                <div className="pg-arch-badge t3">
                  <span className="pg-arch-label">TCN</span>
                  <span className="pg-arch-num">03</span>
                </div>
                <div className="pg-chapter-title-group">
                  <div className="pg-eyebrow-tag">
                    <SparkleIcon />
                    GIAI ĐOẠN VỀ ĐÍCH
                  </div>
                  <h2>Tam cá nguyệt 3</h2>
                  <div className="pg-gold-rule" />
                  <span className="pg-approx-pill">khoảng tuần 28–40 · 3 tháng cuối thai kỳ</span>
                </div>
              </div>

              <div className="pg-quad-grid">
                <div className="pg-quad-cell t3">
                  <div className="pg-quad-cell-header">
                    <BabyIcon />
                    <span>Con đang phát triển</span>
                  </div>
                  <p>
                    Thai tiếp tục tăng trưởng và hoàn thiện. Về cuối thai kỳ,
                    bác sĩ đánh giá ngôi thai để tư vấn hướng sinh phù hợp.
                  </p>
                </div>

                <div className="pg-quad-cell t3">
                  <div className="pg-quad-cell-header">
                    <HeartPulseIcon />
                    <span>Mẹ có thể cảm thấy</span>
                  </div>
                  <p>
                    Bụng nặng, khó ngủ, mệt, đi tiểu nhiều. Có thể có những cơn
                    gò không đều. Cách phân biệt cơn gò thường với dấu hiệu
                    chuyển dạ sẽ do bác sĩ hướng dẫn riêng cho từng mẹ.
                  </p>
                </div>

                <div className="pg-quad-cell t3">
                  <div className="pg-quad-cell-header">
                    <CheckListIcon />
                    <span>Mẹ nên làm</span>
                  </div>
                  <ul>
                    <li>Khám thường xuyên hơn theo lịch bác sĩ hẹn.</li>
                    <li>
                      <strong>Để ý cử động thai mỗi ngày.</strong> Không có con
                      số cử động “chuẩn” cho mọi thai; điều quan trọng là thay
                      đổi so với thường ngày. Thấy giảm hoặc ngừng thì đi khám
                      ngay.
                    </li>
                    <li>Tiêm phòng theo chỉ định (Tdap, cúm).</li>
                    <li>
                      Chuẩn bị sẵn sàng cho kỳ sinh nở (xem mục Chuẩn bị sinh).
                    </li>
                  </ul>
                </div>

                <div className="pg-quad-cell t3">
                  <div className="pg-quad-cell-header">
                    <CalendarCheckIcon />
                    <span>Mốc khám trọng tâm</span>
                  </div>
                  <p>
                    Tiêm phòng, tầm soát liên cầu khuẩn nhóm B (GBS), đánh giá
                    ngôi thai, thống nhất kế hoạch sinh.
                  </p>
                  <span className="pg-cell-tag">
                    Khoảng tuần 28, 36 &amp; hàng tuần
                  </span>
                </div>
              </div>

            </article>
            </div>
          </div>
        </div>
      </div>
      </div>

      {/* ====================================================================
          A4 - A7. CÁC CHỦ ĐỀ CHUNG DẠNG TAB
          ==================================================================== */}
      <div role="region"
        className="pg-topics-section"
        id="topics-section"
        aria-label="Các chủ đề chăm sóc chung suốt thai kỳ"
      >
        <div className="portal-container">
          <div className="pg-section-title-wrap">
            <h2>Chăm sóc sức khỏe toàn diện</h2>
            <div className="pg-gold-rule centered" />
            <p>
              Dinh dưỡng, vận động, xử trí khó chịu và chăm sóc tinh thần trong thai kỳ.
            </p>
          </div>

          <div className="pg-tabs-nav" role="tablist">
            <button
              type="button"
              role="tab"
              aria-selected={activeTopicTab === 'dinh-duong'}
              className={`pg-tab-btn ${activeTopicTab === 'dinh-duong' ? 'active' : ''}`}
              onClick={() => setActiveTopicTab('dinh-duong')}
            >
              <LeafIcon />
              <span>Dinh dưỡng &amp; Vi chất</span>
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={activeTopicTab === 'van-dong'}
              className={`pg-tab-btn ${activeTopicTab === 'van-dong' ? 'active' : ''}`}
              onClick={() => setActiveTopicTab('van-dong')}
            >
              <ActivityIcon />
              <span>Vận động &amp; Sinh hoạt</span>
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={activeTopicTab === 'kho-chiu'}
              className={`pg-tab-btn ${activeTopicTab === 'kho-chiu' ? 'active' : ''}`}
              onClick={() => setActiveTopicTab('kho-chiu')}
            >
              <StethoscopeIcon />
              <span>Khó chịu thường gặp</span>
            </button>
            <button
              type="button"
              role="tab"
              aria-selected={activeTopicTab === 'tinh-than'}
              className={`pg-tab-btn ${activeTopicTab === 'tinh-than' ? 'active' : ''}`}
              onClick={() => setActiveTopicTab('tinh-than')}
            >
              <HeartHandIcon />
              <span>Sức khỏe tinh thần</span>
            </button>
          </div>

          <div className="pg-tab-content">
            {/* TAB 1: DINH DƯỠNG & VI CHẤT (A4) */}
            {activeTopicTab === 'dinh-duong' && (
              <div>
                <h3 className="pg-tab-title">
                  Dinh dưỡng và bổ sung vi chất thai kỳ
                </h3>
                <p className="pg-tab-lead">
                  Ăn đa dạng, đủ chất và an toàn thực phẩm quan trọng hơn ăn
                  thật nhiều. Lượng cần thiết và mức tăng cân phù hợp khác nhau
                  tùy mẹ (cân nặng trước khi mang thai, sức khỏe nền), nên bác
                  sĩ sẽ hướng dẫn riêng.
                </p>

                <div className="pg-topic-grid-2">
                  <div className="pg-topic-box">
                    <h4>💊 Vi chất quan trọng</h4>
                    <ul>
                      <li>
                        <strong>Axit folic: 400 µg mỗi ngày</strong>, bắt đầu từ
                        khi dự định có thai (lý tưởng trước vài tháng) và tiếp
                        tục đến hết tuần 12. Giúp giảm nguy cơ dị tật ống thần
                        kinh. Nhóm có nguy cơ cao hơn có thể cần liều khác do
                        bác sĩ kê. Thực phẩm giàu folate: rau lá xanh đậm, đậu,
                        ngũ cốc bổ sung vi chất.
                      </li>
                      <li>
                        <strong>Vitamin D, sắt, canxi, i-ốt, DHA:</strong> có
                        trong thực phẩm đa dạng; việc bổ sung và liều lượng do
                        bác sĩ chỉ định dựa trên nhu cầu thực tế. Mẹ không tự
                        mua liều cao.
                      </li>
                      <li>
                        <strong>Vitamin A (retinol):</strong> không tự bổ sung
                        liều cao trong thai kỳ. Nếu dùng đa vi chất, mẹ kiểm tra
                        thành phần với bác sĩ hoặc dược sĩ.
                      </li>
                    </ul>
                  </div>

                  <div className="pg-topic-box">
                    <h4>🥗 Nên ăn đa dạng</h4>
                    <ul>
                      <li>Rau và trái cây tươi nhiều màu sắc.</li>
                      <li>Ngũ cốc nguyên hạt, gạo lứt, yến mạch.</li>
                      <li>
                        Đạm chất lượng: thịt nạc, cá, trứng, đậu, đậu phụ (luôn
                        nấu chín kỹ).
                      </li>
                      <li>Sữa và các chế phẩm từ sữa đã qua tiệt trùng.</li>
                      <li>Uống đủ nước sạch mỗi ngày.</li>
                    </ul>
                  </div>
                </div>

                <div className="pg-topic-grid-2">
                  <div className="pg-topic-box">
                    <h4>🚫 Nên tránh hoặc hạn chế</h4>
                    <ul>
                      <li>
                        <strong>Rượu bia:</strong> không có mức an toàn đã biết
                        trong thai kỳ.
                      </li>
                      <li>
                        <strong>Thuốc lá:</strong> ngừng hút và tránh hít khói
                        thuốc thụ động từ người khác.
                      </li>
                      <li>
                        Thịt, hải sản, trứng chưa nấu chín kỹ (nguy cơ vi khuẩn,
                        ký sinh trùng).
                      </li>
                      <li>
                        Sữa chưa tiệt trùng và các loại phô mai mềm làm từ sữa
                        chưa tiệt trùng.
                      </li>
                      <li>
                        Gan động vật (chứa hàm lượng vitamin A dạng retinol rất
                        cao).
                      </li>
                      <li>
                        Cá có thể chứa nhiều thủy ngân (cá mập, cá kiếm, cá thu
                        vua): tránh. Mẹ hỏi bác sĩ về loại cá và lượng phù hợp.
                      </li>
                      <li>
                        Cà phê, trà đặc, nước tăng lực: hạn chế, mẹ hỏi bác sĩ
                        mức phù hợp.
                      </li>
                      <li>
                        Thực phẩm chức năng, thảo dược: không tự dùng khi chưa
                        hỏi bác sĩ.
                      </li>
                    </ul>
                  </div>

                  <div className="pg-topic-box">
                    <h4>🛡️ Vệ sinh thực phẩm &amp; Ốm nghén</h4>
                    <ul>
                      <li>
                        <strong>An toàn thực phẩm:</strong> rửa tay và rửa kỹ
                        rau quả, tách dao thớt sống chín, hâm nóng thức ăn thừa
                        thật kỹ, không để thức ăn nấu chín ở nhiệt độ phòng quá
                        lâu.
                      </li>
                      <li>
                        <strong>Gợi ý cho mẹ buồn nôn, ốm nghén:</strong> chia
                        nhỏ bữa ăn (5–6 bữa nhẹ), uống nước từng ngụm, tránh mùi
                        gây khó chịu.
                      </li>
                      <li>
                        <em>
                          Lưu ý: Nôn nhiều đến mức không ăn uống được thì cần đi
                          khám ngay (xem mục A8).
                        </em>
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
            )}

            {/* TAB 2: VẬN ĐỘNG & SINH HOẠT (A5) */}
            {activeTopicTab === 'van-dong' && (
              <div>
                <h3 className="pg-tab-title">
                  Vận động, nghỉ ngơi và sinh hoạt thường nhật
                </h3>
                <p className="pg-tab-lead">
                  Duy trì lối sống năng động và nghỉ ngơi hợp lý giúp mẹ cải
                  thiện tuần hoàn, giảm đau mỏi và chuẩn bị thể lực tốt nhất cho
                  cuộc sinh.
                </p>

                <div className="pg-topic-grid-2">
                  <div className="pg-topic-box">
                    <h4>🏃‍♀️ Vận động thể chất an toàn</h4>
                    <ul>
                      <li>
                        Hoạt động thể chất đều đặn ở mức nhẹ đến vừa thường được
                        khuyến khích trong thai kỳ bình thường, như đi bộ, bơi,
                        yoga hoặc các bài tập dành cho mẹ bầu.
                      </li>
                      <li>
                        <strong>Mẹ hỏi bác sĩ trước khi bắt đầu</strong>, đặc
                        biệt khi có bệnh nền, dọa sảy, dọa sinh non hoặc bánh
                        nhau bất thường.
                      </li>
                      <li>
                        <strong>Tránh:</strong> các môn va chạm hoặc dễ té ngã,
                        hoạt động quá sức. Mẹ vận động ở mức{' '}
                        <em>
                          vẫn nói chuyện được bình thường mà không bị ngắt hơi
                          (talk test)
                        </em>
                        .
                      </li>
                      <li>
                        <strong>Dừng ngay và liên hệ bác sĩ nếu:</strong> chóng
                        mặt, đau ngực, khó thở bất thường, ra máu hoặc rỉ dịch
                        âm đạo, đau bụng, cơn co thắt đều.
                      </li>
                    </ul>
                  </div>

                  <div className="pg-topic-box">
                    <h4>😴 Ngủ nghỉ, thuốc &amp; Đi lại</h4>
                    <ul>
                      <li>
                        <strong>Tư thế ngủ:</strong> Nhiều bác sĩ khuyên mẹ nằm
                        nghiêng ở giai đoạn cuối thai kỳ; mẹ hỏi bác sĩ tư thế
                        phù hợp. Kê gối giữa hai chân hoặc dưới bụng có thể giúp
                        dễ chịu hơn.
                      </li>
                      <li>
                        <strong>Thuốc và hóa chất:</strong> Không tự dùng thuốc
                        (kể cả thuốc không kê đơn) và thảo dược. Mẹ nói với bất
                        kỳ bác sĩ hay dược sĩ nào rằng mình đang mang thai. Hạn
                        chế tiếp xúc hóa chất độc hại, thuốc trừ sâu, khói
                        thuốc.
                      </li>
                      <li>
                        <strong>Đi lại và du lịch:</strong> Mẹ hỏi bác sĩ trước
                        chuyến đi xa, nhất là gần ngày sinh hoặc khi thai nguy
                        cơ cao.
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
            )}

            {/* TAB 3: KHÓ CHỊU THƯỜNG GẶP (A6) */}
            {activeTopicTab === 'kho-chiu' && (
              <div>
                <h3 className="pg-tab-title">
                  Những khó chịu thường gặp và cách xử trí an toàn
                </h3>
                <p className="pg-tab-lead">
                  Trang bị kiến thức tự chăm sóc an toàn tại nhà. Luôn chú ý dấu
                  hiệu cần đi khám y tế và không tự ý dùng thuốc điều trị.
                </p>

                <div className="pg-discomfort-grid">
                  <div className="pg-discomfort-card">
                    <div className="pg-discomfort-title">
                      1. Buồn nôn, nôn (ốm nghén)
                    </div>
                    <div className="pg-discomfort-splits">
                      <div className="pg-discomfort-try">
                        <strong>Mẹ có thể thử:</strong>
                        Chia nhỏ bữa, uống nước từng ngụm, ngậm lát gừng tươi,
                        tránh mùi thức ăn gây kích thích.
                      </div>
                      <div className="pg-discomfort-doctor">
                        <strong>Mẹ cần đi khám khi:</strong>
                        Nôn ói nhiều liên tục, không ăn uống được gì, sụt cân,
                        kiệt sức hoặc chóng mặt lả người.
                      </div>
                    </div>
                  </div>

                  <div className="pg-discomfort-card">
                    <div className="pg-discomfort-title">
                      2. Ợ nóng, trào ngược
                    </div>
                    <div className="pg-discomfort-splits">
                      <div className="pg-discomfort-try">
                        <strong>Mẹ có thể thử:</strong>
                        Ăn chậm, chia nhỏ bữa, không nằm ngay sau khi ăn, kê cao
                        đầu giường khi ngủ khoảng 15 cm.
                      </div>
                      <div className="pg-discomfort-doctor">
                        <strong>Mẹ cần đi khám khi:</strong>
                        Đau dữ dội vùng ngực/thượng vị, đau kéo dài không đỡ
                        hoặc kèm theo khó thở.
                      </div>
                    </div>
                  </div>

                  <div className="pg-discomfort-card">
                    <div className="pg-discomfort-title">
                      3. Táo bón thai kỳ
                    </div>
                    <div className="pg-discomfort-splits">
                      <div className="pg-discomfort-try">
                        <strong>Mẹ có thể thử:</strong>
                        Tăng rau xanh, trái cây, chất xơ tự nhiên, uống đủ nước
                        ấm mỗi ngày, duy trì vận động nhẹ.
                      </div>
                      <div className="pg-discomfort-doctor">
                        <strong>Mẹ cần đi khám khi:</strong>
                        Táo bón kéo dài nhiều ngày, đau bụng quặn thắt nhiều,
                        hoặc đi ngoài ra máu.
                      </div>
                    </div>
                  </div>

                  <div className="pg-discomfort-card">
                    <div className="pg-discomfort-title">
                      4. Đau lưng, đau mỏi người
                    </div>
                    <div className="pg-discomfort-splits">
                      <div className="pg-discomfort-try">
                        <strong>Mẹ có thể thử:</strong>
                        Giữ tư thế ngồi thẳng, nghỉ ngơi, kê gối ôm, tập các
                        động tác giãn cơ nhẹ nhàng, mang giày đế bằng.
                      </div>
                      <div className="pg-discomfort-doctor">
                        <strong>Mẹ cần đi khám khi:</strong>
                        Đau dữ dội, đau khởi phát theo cơn đều đặn, hoặc đau kèm
                        theo ra máu, rỉ dịch âm đạo.
                      </div>
                    </div>
                  </div>

                  <div className="pg-discomfort-card">
                    <div className="pg-discomfort-title">
                      5. Chuột rút ở bắp chân
                    </div>
                    <div className="pg-discomfort-splits">
                      <div className="pg-discomfort-try">
                        <strong>Mẹ có thể thử:</strong>
                        Kéo giãn cơ bắp chân nhẹ nhàng (gập bàn chân về phía đầu
                        gối), xoa bóp, vận động đều, uống đủ nước.
                      </div>
                      <div className="pg-discomfort-doctor">
                        <strong>Mẹ cần đi khám khi:</strong>
                        Bắp chân sưng đỏ, nóng rát, đau nhiều một bên chân (nghi
                        ngờ huyết khối tĩnh mạch).
                      </div>
                    </div>
                  </div>

                  <div className="pg-discomfort-card">
                    <div className="pg-discomfort-title">
                      6. Phù nhẹ ở chân, bàn chân
                    </div>
                    <div className="pg-discomfort-splits">
                      <div className="pg-discomfort-try">
                        <strong>Mẹ có thể thử:</strong>
                        Nâng chân cao khi nghỉ ngơi, tránh đứng hoặc ngồi bắt
                        chéo chân quá lâu.
                      </div>
                      <div className="pg-discomfort-doctor">
                        <strong>Mẹ cần đi khám khi:</strong>
                        Phù nặng rõ rệt ở mặt hoặc hai bàn tay, hoặc tình trạng
                        phù xuất hiện đột ngột (dấu hiệu tiền sản giật).
                      </div>
                    </div>
                  </div>

                  <div className="pg-discomfort-card">
                    <div className="pg-discomfort-title">
                      7. Cơn gò không đều (Braxton Hicks)
                    </div>
                    <div className="pg-discomfort-splits">
                      <div className="pg-discomfort-try">
                        <strong>Mẹ có thể thử:</strong>
                        Đổi tư thế hoạt động, ngồi nghỉ ngơi thư giãn, uống một
                        ly nước lọc lớn, hít thở sâu.
                      </div>
                      <div className="pg-discomfort-doctor">
                        <strong>Mẹ cần đi khám khi:</strong>
                        Cơn gò xuất hiện đều đặn, khoảng cách ngắn dần, mạnh dần
                        kèm đau, ra máu hoặc rỉ nước âm đạo.
                      </div>
                    </div>
                  </div>
                </div>
              </div>
            )}

            {/* TAB 4: SỨC KHỎE TINH THẦN (A7) */}
            {activeTopicTab === 'tinh-than' && (
              <div>
                <h3 className="pg-tab-title">
                  Sức khỏe tinh thần và tâm lý thai kỳ
                </h3>
                <p className="pg-tab-lead">
                  Tâm trạng thay đổi, lo lắng khi mang thai là điều nhiều mẹ
                  trải qua. Mẹ nên nói với bác sĩ hoặc người thân khi có những
                  dấu hiệu sau: buồn kéo dài, mất hứng thú với những điều trước
                  đây thích, lo âu dữ dội, ngủ hoặc ăn uống rối loạn nhiều ngày
                  liền.
                </p>

                <div className="pg-topic-grid-2">
                  <div
                    className="pg-topic-box"
                    style={{ background: '#FFF0F0', borderColor: '#FFCDD2' }}
                  >
                    <h4 style={{ color: '#D9381E' }}>⚠️ Hỗ trợ khẩn cấp</h4>
                    <p style={{ color: '#183153' }}>
                      Nếu mẹ có ý nghĩ làm hại bản thân hoặc em bé, hãy liên hệ
                      ngay người thân hoặc bác sĩ, hoặc gọi cấp cứu.
                    </p>
                    <p
                      style={{
                        fontWeight: 700,
                        color: '#D9381E',
                        fontSize: 16,
                      }}
                    >
                      Đường dây cấp cứu và tư vấn sản khoa 24/7 của Tâm An: 1900
                      6868
                    </p>
                    <p style={{ fontStyle: 'italic', margin: 0 }}>
                      Mẹ không phải tự chịu đựng một mình. Bác sĩ và nữ hộ sinh
                      luôn ở đây để đồng hành cùng mẹ.
                    </p>
                  </div>

                  <div className="pg-topic-box">
                    <h4>👨‍👩‍👧 Gợi ý cho người nhà (chồng và gia đình)</h4>
                    <ul>
                      <li>
                        Chủ động lắng nghe, đồng cảm mà không phán xét hay gạt
                        đi cảm xúc của mẹ.
                      </li>
                      <li>
                        Chia sẻ việc nhà, chăm sóc bữa ăn giàu dinh dưỡng và an
                        toàn.
                      </li>
                      <li>
                        Cùng mẹ đi khám thai định kỳ để nắm rõ tiến trình phát
                        triển của con.
                      </li>
                      <li>
                        Kịp thời báo cho bác sĩ khi thấy mẹ có những biểu hiện
                        lo âu, thu mình hoặc thay đổi cảm xúc đáng lo ngại.
                      </li>
                    </ul>
                  </div>
                </div>
              </div>
            )}
          </div>
        </div>
      </div>

      {/* ====================================================================
          A9. CHUẨN BỊ SINH VÀ HẬU SẢN
          ==================================================================== */}
      <div role="region"
        className="pg-birth-section"
        id="birth-prep-section"
        aria-label="Chuẩn bị sinh và chăm sóc sau sinh"
      >
        <div className="portal-container">
          <div className="pg-section-title-wrap">
            <h2>Chuẩn bị sinh và chăm sóc sau sinh</h2>
            <div className="pg-gold-rule centered" />
            <p>
              Những điều cần chuẩn bị trước và sau khi sinh.
            </p>
          </div>

          <div className="pg-birth-grid">
            <div className="pg-birth-card">
              <h3>1. Phương pháp sinh &amp; Kế hoạch sinh</h3>
              <p>
                <strong>Chọn phương pháp sinh:</strong> Sinh thường hay mổ lấy
                thai được quyết định cùng bác sĩ dựa trên sức khỏe của mẹ và
                thai. Mẹ nên chủ động hỏi bác sĩ từ tam cá nguyệt 3.
              </p>
              <p>
                <strong>Kế hoạch sinh:</strong> Mẹ ghi lại mong muốn (người đi
                cùng, giảm đau, chăm sóc sau sinh, cho con bú sớm) để trao đổi
                với bác sĩ.
              </p>
            </div>

            <div className="pg-birth-card">
              <h3>2. Giấy tờ &amp; Đồ dùng mang đi sinh</h3>
              <ul>
                <li>
                  <strong>Giấy tờ cần mang:</strong> sổ khám thai, toàn bộ kết
                  quả xét nghiệm và siêu âm, giấy tờ tùy thân (CCCD), thẻ bảo
                  hiểm y tế (nếu có).
                </li>
                <li>
                  <strong>Đồ dùng:</strong> Hỏi nơi dự sinh về danh sách đồ dùng
                  cần chuẩn bị cho mẹ và bé.
                </li>
              </ul>
            </div>

            <div className="pg-birth-card">
              <h3>3. Dấu hiệu chuyển dạ &amp; Quá ngày dự sinh</h3>
              <p>
                <strong>Dấu hiệu chuyển dạ:</strong> cơn co tử cung đều đặn
                (khoảng 3–5 phút/cơn), mạnh dần, đau tăng lên; vỡ ối; ra dịch
                hồng/máu. Thời điểm cần đến bệnh viện tùy từng mẹ (người sinh
                lần đầu, thai nguy cơ cao, nhà xa bệnh viện), nên bác sĩ sẽ dặn
                riêng ở lần khám cuối. Khi không chắc, mẹ gọi{' '}
                <strong>1900 6868</strong>.
              </p>
              <p>
                <strong>Quá ngày dự sinh:</strong> Nếu đến khoảng tuần 41 chưa
                chuyển dạ, mẹ cần quay lại khám để bác sĩ quyết định.
              </p>
            </div>

            <div className="pg-birth-card">
              <h3>4. Chăm sóc sau sinh (Hậu sản)</h3>
              <p>
                Mẹ vẫn cần theo dõi sát sao sau khi sinh. Các dấu hiệu nguy hiểm
                cũng có thể xảy ra sau sinh và mẹ cần liên hệ bác sĩ ngay khi
                gặp:
              </p>
              <ul>
                <li>
                  Chảy máu âm đạo nhiều bất thường (ướt đẫm băng trong 1 giờ).
                </li>
                <li>Sốt cao, sản dịch có mùi hôi.</li>
                <li>
                  Đau hoặc sưng tấy một bên bắp chân, đau đầu dữ dội, khó thở.
                </li>
                <li>
                  Vết mổ hoặc vết khâu tầng sinh môn không lành, chảy dịch.
                </li>
                <li>Tâm trạng suy sụp, kiệt quệ, trầm cảm sau sinh.</li>
              </ul>
            </div>
          </div>
        </div>
      </div>

      {/* ====================================================================
          A8. DẤU HIỆU CẦN ĐI KHÁM NGAY (CỐ ĐỊNH, KHÔNG ẨN TRONG TAB/ACCORDION)
          ==================================================================== */}
      <div role="region"
        className="pg-emergency-section"
        id="emergency-warning"
        aria-label="Cảnh báo an toàn y tế khẩn cấp"
      >
        <div className="portal-container">
          <div className="pg-emergency-box">
            <div className="pg-emergency-head">
              <div className="pg-emergency-head-icon">
                <AlertTriangleIcon />
              </div>
              <div>
                <div className="pg-eyebrow-tag" style={{ color: '#dc2626' }}>
                  <AlertTriangleIcon />
                  AN TOÀN Y TẾ TRỌNG YẾU
                </div>
                <h2>Dấu hiệu cần đi khám ngay</h2>
                <span className="pg-emergency-badge">
                  KHỐI AN TOÀN TRỌNG YẾU — LUÔN HIỂN THỊ CỐ ĐỊNH
                </span>
              </div>
            </div>

            <p className="pg-emergency-intro">
              Mẹ biết cơ thể mình nhất. Nếu có điều gì khiến mẹ lo lắng, hãy
              liên hệ bác sĩ ngay, kể cả khi mẹ không chắc đó có phải dấu hiệu
              nguy hiểm hay không.
            </p>

            <div className="pg-emergency-tiers">
              {/* NHÓM 1: CẤP CỨU KHẨN CẤP */}
              <div className="pg-tier-card pg-tier-1">
                <h3>
                  🚨 Nhóm 1. Gọi cấp cứu 115 hoặc đến ngay cấp cứu gần nhất
                </h3>
                <ul className="pg-tier-list">
                  <li>Khó thở, thở dốc bất thường.</li>
                  <li>Đau ngực dữ dội hoặc tim đập nhanh bất thường.</li>
                  <li>Lên cơn co giật hoặc mất ý thức.</li>
                  <li>Có ý nghĩ muốn làm hại bản thân hoặc em bé.</li>
                </ul>
              </div>

              {/* NHÓM 2: LIÊN HỆ BÁC SĨ NGAY */}
              <div className="pg-tier-card pg-tier-2">
                <h3>⚠️ Nhóm 2. Liên hệ bác sĩ ngay</h3>
                <p className="pg-tier-instruction">Nếu chưa liên lạc được thì đến cơ sở cấp cứu.</p>
                <ul className="pg-tier-list">
                  <li>
                    Ra máu âm đạo, hoặc rỉ dịch từ âm đạo (nghi ngờ vỡ ối), hoặc
                    ra dịch có mùi hôi.
                  </li>
                  <li>Đau bụng dữ dội, quặn thắt liên tục không dứt.</li>
                  <li>
                    Thai cử động ít đi hoặc ngừng cử động so với thường ngày.
                  </li>
                  <li>Đau đầu dữ dội không hết hoặc tăng dần.</li>
                  <li>Chóng mặt nghiêm trọng hoặc ngất xỉu.</li>
                  <li>Nhìn mờ, hoa mắt hoặc thay đổi thị lực.</li>
                  <li>Sốt cao (trên 38°C).</li>
                  <li>
                    Buồn nôn, nôn nhiều và nặng, không giống ốm nghén thông
                    thường.
                  </li>
                  <li>
                    Phù nặng ở mặt hoặc bàn tay, khác với phù nhẹ thường gặp.
                  </li>
                  <li>Sưng, tấy đỏ, đau nhiều ở một bên chân.</li>
                  <li>Mệt lả bất thường, kiệt sức không rõ nguyên nhân.</li>
                </ul>
              </div>
            </div>

            <div className="pg-emergency-hotline-bar">
              <div className="pg-emergency-hotline-text">
                Tổng đài Cấp cứu và Tư vấn sản khoa 24/7 của Tâm An Hospital:
                <div className="pg-emergency-hotline-number">📞 1900 6868</div>
              </div>
              <a href="tel:19006868" className="pg-btn-call-now">
                <PhoneCallIcon />
                <span>Gọi cấp cứu ngay</span>
              </a>
            </div>

            <p className="pg-emergency-note">
              <strong>Lưu ý:</strong> Khi đến bất kỳ cơ sở y tế nào, mẹ nói rõ mình đang mang
              thai (và số tuần nếu nhớ). Danh sách này không bao gồm mọi triệu
              chứng có thể xảy ra.
            </p>
          </div>
        </div>
      </div>

      {/* ====================================================================
          A10. HỎI ĐÁP THƯỜNG GẶP (ACCORDION)
          ==================================================================== */}
      <div role="region"
        className="pg-faq-section"
        id="faq-section"
        aria-label="Câu hỏi thường gặp về thai kỳ"
      >
        <div className="portal-container">
          <div className="pg-section-title-wrap">
            <h2>Hỏi đáp thường gặp trong thai kỳ</h2>
            <div className="pg-gold-rule centered" />
            <p>Tìm nhanh nội dung theo tuần thai và những phần mẹ cần xem khi chuẩn bị sinh.</p>
          </div>

          <div className="pg-faq-list">
            {FAQ_ITEMS.map((item, index) => {
              const isOpen = openFaqIndex === index;
              const answerId = `pg-faq-answer-${index}`;

              return (
                <div
                  key={item.q}
                  className={`pg-faq-item ${isOpen ? 'is-open' : ''}`}
                >
                  <button
                    type="button"
                    className="pg-faq-question"
                    onClick={() => toggleFaq(index)}
                    aria-expanded={isOpen}
                    aria-controls={answerId}
                  >
                    <span>{item.q}</span>
                    <ChevronDownIcon className="pg-faq-chevron" />
                  </button>
                  <div id={answerId} className="pg-faq-answer" hidden={!isOpen}>
                    <p>{item.a}</p>
                  </div>
                </div>
              );
            })}
          </div>
        </div>
      </div>
      </section></main>

      {/* ====================================================================
          B1 / B8. DẢI CỐ ĐỊNH DƯỚI ĐÁY MÀN HÌNH (STICKY EMERGENCY PILL)
          ==================================================================== */}
      {!footerVisible && <div
        className="pg-floating-bar"
        role="complementary"
        aria-label="Thanh cấp cứu nhanh"
      >
        <a
          href="#emergency-warning"
          className="pg-floating-link"
          onClick={(e) => {
            e.preventDefault();
            scrollToSection('emergency-warning');
          }}
        >
          <AlertTriangleIcon />
          <span>Dấu hiệu cần đi khám ngay</span>
        </a>
        <a href="tel:19006868" className="pg-floating-call-btn">
          <PhoneCallIcon />
          <span>1900 6868</span>
        </a>
      </div>}

      <PublicPortalFooter />
      <ChatbotLauncher />
    </div>
  );
};

export default PatientPregnancyGuidePage;
