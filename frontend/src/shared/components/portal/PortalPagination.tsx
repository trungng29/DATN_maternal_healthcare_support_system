import { ChevronLeft, ChevronRight } from 'lucide-react';
import '../../../styles/portal-pagination.css';

function getPageNumbers(currentPage: number, totalPages: number): (number | 'ellipsis')[] {
  if (totalPages <= 7) return Array.from({ length: totalPages }, (_, index) => index + 1);
  if (currentPage <= 4) return [1, 2, 3, 4, 5, 'ellipsis', totalPages];
  if (currentPage >= totalPages - 3) {
    return [1, 'ellipsis', totalPages - 4, totalPages - 3, totalPages - 2, totalPages - 1, totalPages];
  }
  return [1, 'ellipsis', currentPage - 1, currentPage, currentPage + 1, 'ellipsis', totalPages];
}

type PortalPaginationProps = {
  currentPage: number;
  totalPages: number;
  onPageChange: (page: number) => void;
  label: string;
};

export function PortalPagination({ currentPage, totalPages, onPageChange, label }: PortalPaginationProps) {
  if (totalPages <= 1) return null;

  return (
    <nav className="psc-pagination" aria-label={label}>
      <button type="button" className="psc-page-arrow" onClick={() => onPageChange(currentPage - 1)} disabled={currentPage === 1} aria-label="Trang trước">
        <ChevronLeft size={16} aria-hidden="true" />
        <span>Trước</span>
      </button>

      <div className="psc-page-numbers">
        {getPageNumbers(currentPage, totalPages).map((page, index) => (
          page === 'ellipsis' ? (
            <span key={`ellipsis-${index}`} className="psc-page-ellipsis" aria-hidden="true">…</span>
          ) : (
            <button
              key={page}
              type="button"
              className={`psc-page-num${currentPage === page ? ' active' : ''}`}
              onClick={() => onPageChange(page)}
              aria-current={currentPage === page ? 'page' : undefined}
            >
              {page}
            </button>
          )
        ))}
      </div>

      <button type="button" className="psc-page-arrow" onClick={() => onPageChange(currentPage + 1)} disabled={currentPage === totalPages} aria-label="Trang sau">
        <span>Sau</span>
        <ChevronRight size={16} aria-hidden="true" />
      </button>
    </nav>
  );
}
