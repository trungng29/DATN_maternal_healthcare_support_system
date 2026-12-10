import './portal-brand.css';

export function PortalBrand() {
  return (
    <span className="portal-brand-mark">
      <img
        src="/brand/logo-symbol-ui.png"
        width={185}
        height={192}
        alt="Bệnh viện Phụ sản Tâm An"
        className="portal-brand-symbol"
      />
      <span className="portal-brand-typography">
        <span className="portal-brand-heading">
          <span className="brand-name-main">TÂM AN</span>
          <span className="brand-badge-sub">HOSPITAL</span>
        </span>
        <span className="portal-brand-slogan-text">
          Trọn vẹn yêu thương, vẹn toàn{' '}
          <strong className="slogan-accent">yên tâm</strong>
        </span>
      </span>
    </span>
  );
}
