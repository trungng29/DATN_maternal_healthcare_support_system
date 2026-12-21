import { afterEach, describe, expect, it, vi } from 'vitest';
import { cleanup, render, screen, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { AdminLayout } from './AdminLayout';

vi.mock('../../app/AuthSessionProvider', () => ({
  useAuthSession: () => ({ user: { userId: 'admin', role: 'ADMIN', email: 'admin@antam.local' } }),
}));

const key = 'an-tam-admin-sidebar-collapsed';
const managerKey = 'an-tam-clinic-manager-sidebar-collapsed';

function mount() {
  const onLogout = vi.fn();
  render(
    <AdminLayout section="services" title="Dịch vụ" description="Bảng giá" onLogout={onLogout}>
      <p>Nội dung quản trị</p>
    </AdminLayout>,
  );
  return { user: userEvent.setup(), onLogout };
}

afterEach(() => {
  cleanup();
  localStorage.removeItem(key);
  localStorage.removeItem(managerKey);
  vi.restoreAllMocks();
});

describe('AdminLayout', () => {
  it('keeps admin links and branding independent of the patient shell', () => {
    mount();
    const nav = screen.getByRole('navigation', { name: 'Quản trị hệ thống' });
    expect(nav.closest('.patient-home-shell, .patient-nav-shell, .admin-shell')).toBeNull();
    expect(screen.getByRole('img', { name: 'Bệnh viện Phụ sản Tâm An' }))
      .toHaveAttribute('src', '/brand/logo-symbol-ui.png');
    expect(within(nav).getAllByRole('link').map(link => link.getAttribute('href'))).toEqual(
      ['overview', 'users', 'doctors', 'specialties', 'patients', 'services', 'audit-log', 'system-health']
        .map(path => '/workspace/admin/' + path),
    );
    expect(within(nav).getByRole('link', { current: 'page' })).toHaveAccessibleName('Dịch vụ & giá');
    expect(screen.getByRole('main')).toHaveTextContent('Nội dung quản trị');
  });

  it('retains accessible actions when collapsed and only writes the admin preference', async () => {
    localStorage.setItem(managerKey, 'false');
    const { user, onLogout } = mount();
    await user.click(screen.getByRole('button', { name: 'Thu gọn thanh điều hướng' }));
    expect(localStorage.getItem(key)).toBe('true');
    expect(localStorage.getItem(managerKey)).toBe('false');
    expect(screen.getByRole('link', { name: 'Bác sĩ' })).toHaveAttribute('href', '/workspace/admin/doctors');
    await user.click(screen.getByRole('button', { name: 'Đăng xuất' }));
    expect(onLogout).toHaveBeenCalledOnce();
    await user.click(screen.getByRole('button', { name: 'Mở rộng thanh điều hướng' }));
    expect(localStorage.getItem(key)).toBe('false');
  });

  it('opens the full menu on a phone even with a collapsed desktop preference', async () => {
    localStorage.setItem(key, 'true');
    const media = window.matchMedia;
    vi.spyOn(window, 'matchMedia').mockImplementation(query => ({
      ...media(query), matches: query === '(max-width: 960px)',
    }));
    const { user } = mount();
    expect(screen.queryByRole('navigation')).toBeNull();
    await user.click(screen.getByRole('button', { name: 'Mở thanh điều hướng' }));
    expect(await screen.findByText('Dịch vụ & giá')).toBeVisible();
    await user.click(screen.getByRole('button', { name: 'Đóng thanh điều hướng' }));
    expect(localStorage.getItem(key)).toBe('true');
  });
});
