export function CatalogLoadError({ title, onRetry }: { title: string; onRetry: () => void }) {
  return (
    <div className="psc-empty-state" role="alert">
      <h3 className="psc-empty-title">{title}</h3>
      <p className="psc-empty-desc">Máy chủ chưa trả về dữ liệu. Bạn có thể tải lại danh sách.</p>
      <button type="button" className="psc-empty-reset-btn" onClick={onRetry}>
        Tải lại
      </button>
    </div>
  );
}
