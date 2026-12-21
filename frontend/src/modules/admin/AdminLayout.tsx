import { useEffect, useState, type ReactNode } from 'react';
import { Drawer } from 'antd';
import {
  ClipboardList, ContactRound, Database, Hospital, LayoutDashboard,
  LogOut, Menu, PanelLeftClose, PanelLeftOpen, Stethoscope, Tags, Users, X,
} from 'lucide-react';
import { AppLink } from '../../app/navigation';
import { UserChip } from '../../shared/components/navigation/UserChip';
import { PortalBrand } from '../../shared/components/portal/PortalBrand';
import styles from './AdminLayout.module.css';

const storageKey = 'an-tam-admin-sidebar-collapsed';
const compactQuery = '(max-width: 960px)';
const groups = [
  {
    label: '',
    links: [{ path: 'overview', label: 'Tổng quan', icon: LayoutDashboard }],
  },
  {
    label: 'Quản lý',
    links: [
      { path: 'users', label: 'Người dùng', icon: Users },
      { path: 'doctors', label: 'Bác sĩ', icon: Stethoscope },
      { path: 'specialties', label: 'Chuyên khoa', icon: Hospital },
      { path: 'patients', label: 'Bệnh nhân', icon: ContactRound },
      { path: 'services', label: 'Dịch vụ & giá', icon: Tags },
    ],
  },
  {
    label: 'Hệ thống',
    links: [
      { path: 'audit-log', label: 'Nhật ký & kiểm toán', icon: ClipboardList },
      { path: 'system-health', label: 'Giám sát & sao lưu', icon: Database },
    ],
  },
];

interface AdminLayoutProps {
  section: string;
  title: string;
  description: string;
  onLogout: () => void;
  children: ReactNode;
}

export function AdminLayout({ section, title, description, onLogout, children }: AdminLayoutProps) {
  const [collapsed, setCollapsed] = useState(() => {
    try {
      return localStorage.getItem(storageKey) === 'true';
    } catch {
      return false;
    }
  });
  const [compact, setCompact] = useState(() => window.matchMedia?.(compactQuery).matches ?? false);
  const [open, setOpen] = useState(false);
  const iconsOnly = !compact && collapsed;
  const toggleLabel = compact ? 'Mở thanh điều hướng'
    : collapsed ? 'Mở rộng thanh điều hướng' : 'Thu gọn thanh điều hướng';
  const ToggleIcon = compact ? Menu : collapsed ? PanelLeftOpen : PanelLeftClose;

  useEffect(() => {
    const media = window.matchMedia?.(compactQuery);
    function resize() {
      setCompact(media.matches);
      setOpen(false);
    }
    media?.addEventListener('change', resize);
    return () => media?.removeEventListener('change', resize);
  }, []);

  useEffect(() => { setOpen(false); }, [section]);

  function toggleMenu() {
    if (compact) {
      setOpen(true);
      return;
    }
    setCollapsed(!collapsed);
    try {
      localStorage.setItem(storageKey, String(!collapsed));
    } catch {
      // Keep the toggle usable when browser storage is disabled.
    }
  }

  const navigation = (
    <aside id="admin-navigation" className={styles.sidebar} data-collapsed={iconsOnly}>
      <div className={styles.brandRow}>
        <AppLink href="/workspace/admin/overview" className={styles.brand}
          aria-label="Tâm An Hospital – Tổng quan" onClick={() => setOpen(false)}>
          <PortalBrand />
        </AppLink>
        {compact && (
          <button type="button" className={styles.toggle} onClick={() => setOpen(false)}
            aria-label="Đóng thanh điều hướng">
            <X size={20} aria-hidden="true" />
          </button>
        )}
      </div>
      <nav className={styles.nav} aria-label="Quản trị hệ thống">
        {groups.map(group => (
          <div key={group.label} className={styles.group}>
            {group.label && !iconsOnly && <p className={styles.groupLabel}>{group.label}</p>}
            {group.links.map(({ path, label, icon: Icon }) => (
              <AppLink
                key={path}
                className={styles.item}
                href={`/workspace/admin/${path}`}
                aria-label={label}
                title={iconsOnly ? label : undefined}
                aria-current={section === path ? 'page' : undefined}
                onClick={() => setOpen(false)}
              >
                <Icon size={19} strokeWidth={1.9} aria-hidden="true" />
                {!iconsOnly && label}
              </AppLink>
            ))}
          </div>
        ))}
      </nav>
      <div className={styles.footer}>
        <button type="button" className={styles.item} onClick={onLogout}
          aria-label="Đăng xuất" title={iconsOnly ? 'Đăng xuất' : undefined}>
          <LogOut size={19} aria-hidden="true" />
          {!iconsOnly && 'Đăng xuất'}
        </button>
      </div>
    </aside>
  );

  return (
    <div className={styles.workspace} data-collapsed={iconsOnly}>
      {compact ? (
        <Drawer
          placement="left"
          aria-label="Điều hướng quản trị"
          size="min(310px, 94vw)"
          closable={false}
          open={open}
          onClose={() => setOpen(false)}
          destroyOnHidden
          styles={{ body: { padding: 0 } }}
        >
          {navigation}
        </Drawer>
      ) : navigation}
      <main id="main-content" className={styles.main}>
        <header className={styles.header}>
          <div className={styles.headerInner}>
            <button type="button" className={styles.toggle} onClick={toggleMenu}
              aria-label={toggleLabel} title={toggleLabel}
              aria-controls={compact && !open ? undefined : 'admin-navigation'}
              aria-expanded={compact ? open : !collapsed}>
              <ToggleIcon size={20} aria-hidden="true" />
            </button>
            <div className={styles.heading}>
              <h1>{title}</h1>
              {description && <p>{description}</p>}
            </div>
            <UserChip onLogout={onLogout} showWorkspaceLink={false} />
          </div>
        </header>
        <div className={styles.content}>{children}</div>
      </main>
    </div>
  );
}
