import { beforeEach, describe, expect, it, vi } from 'vitest';
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { AppRouter } from './AppRouter';
import { navigate } from './navigation';

vi.mock('../modules/patient/pages/PatientAppointmentsPage', () => ({
  PatientAppointmentsPage: () => <h1>Lịch Hẹn Khám Của Tôi</h1>,
}));

vi.mock('../modules/receptionist/pages/ReceptionistWorkspacePage', () => ({
  ReceptionistWorkspacePage: () => <h1>Bàn tiếp đón lễ tân</h1>,
}));

const patientSession = {
  accessToken: 'access',
  refreshToken: 'refresh',
  tokenType: 'Bearer',
  expiresIn: 900,
  user: { userId: 'u1', email: 'patient@example.com', role: 'PATIENT' },
  remember: true,
};

const receptionistSession = {
  accessToken: 'access_rec',
  refreshToken: 'refresh_rec',
  tokenType: 'Bearer',
  expiresIn: 900,
  user: {
    userId: 'r1',
    email: 'demo.receptionist@antam.local',
    role: 'RECEPTIONIST',
  },
  remember: true,
};

const adminSession = {
  accessToken: 'access_admin',
  refreshToken: 'refresh_admin',
  tokenType: 'Bearer',
  expiresIn: 900,
  user: { userId: 'a1', email: 'admin@example.com', role: 'ADMIN' },
  remember: true,
};

beforeEach(() => {
  window.localStorage.clear();
  window.sessionStorage.clear();
  window.history.replaceState({}, '', '/dang-nhap');
  vi.stubGlobal('scrollTo', vi.fn());
});

it('keeps a stored session and can retry after a temporary API failure', async () => {
  window.localStorage.setItem('an-tam-auth-session', JSON.stringify(receptionistSession));
  window.history.replaceState({}, '', '/workspace/receptionist/overview');
  const fetch = vi.fn()
    .mockRejectedValueOnce(new TypeError('Network unavailable'))
    .mockResolvedValueOnce(Response.json({ user: receptionistSession.user }));
  vi.stubGlobal('fetch', fetch);
  render(<AppRouter />);

  expect(await screen.findByRole('heading', { name: 'Chưa kết nối được với máy chủ' })).toBeInTheDocument();
  expect(window.localStorage.getItem('an-tam-auth-session')).toBe(JSON.stringify(receptionistSession));
  fireEvent.click(screen.getByRole('button', { name: 'Thử lại' }));

  expect(await screen.findByRole('heading', { name: 'Bàn tiếp đón lễ tân' })).toBeInTheDocument();
  expect(fetch).toHaveBeenCalledTimes(2);
});

describe('AppRouter patient flow', () => {
  it.each(['/dat-lich', '/lich-hen', '/ho-so-kham', '/lich-uong-thuoc'])('requires patient login before opening %s', async (path) => {
    window.history.replaceState({}, '', path);
    render(<AppRouter />);

    await waitFor(() => expect(window.location.pathname).toBe('/dang-nhap'));
    expect(await screen.findByRole('heading', { name: 'Chào mừng trở lại' })).toBeTruthy();
  });

  it.each(['/ho-so-kham', '/lich-uong-thuoc'])('redirects a signed-in patient from %s to appointments', async (path) => {
    window.localStorage.setItem('an-tam-auth-session', JSON.stringify(patientSession));
    const fetchMock = vi.fn(async (url: string | URL | Request) => {
      const address = url instanceof Request ? url.url : String(url);
      if (address.endsWith('/auth/me')) return Response.json({ user: patientSession.user });
      if (address.endsWith('/api/patients/me')) return Response.json({ data: { id: 'patient-1' } });
      if (address.endsWith('/unread-count')) return Response.json({ count: 0 });
      return Response.json({ items: [] });
    });
    vi.stubGlobal('fetch', fetchMock);
    window.history.replaceState({}, '', path);
    render(<AppRouter />);

    await waitFor(() => expect(window.location.pathname).toBe('/lich-hen'));
    expect(await screen.findByRole('heading', { name: 'Lịch Hẹn Khám Của Tôi' })).toBeInTheDocument();
  });

  it('redirects /tong-quan to home', async () => {
    window.localStorage.setItem(
      'an-tam-auth-session',
      JSON.stringify(patientSession),
    );
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ user: patientSession.user }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      }),
    );
    vi.stubGlobal('fetch', fetchMock);
    window.history.replaceState({}, '', '/tong-quan');
    render(<AppRouter />);
    await waitFor(() => expect(window.location.pathname).toBe('/'));
  });
});

describe('AppRouter login routes', () => {
  it('opens the recovery pages from their public URLs', async () => {
    window.history.replaceState({}, '', '/quen-mat-khau');
    render(<AppRouter />);
    expect(await screen.findByTestId('forgot-password-view')).toBeTruthy();

    act(() => navigate('/reset-password?token=example-token'));
    expect(await screen.findByTestId('reset-password-view')).toBeTruthy();
    expect(window.location.search).toBe('?token=example-token');
  });

  it.each(['/admin/login', '/admin/dang-nhap'])('does not expose the removed %s page', async (path) => {
    window.history.replaceState({}, '', path);
    render(<AppRouter />);
    expect(await screen.findByRole('heading', { name: 'Trang này không tồn tại' })).toBeInTheDocument();
    expect(window.location.pathname).toBe(path);
    expect(screen.queryByTestId('login-view')).toBeNull();
  });

  it('redirects an anonymous admin workspace visit to the shared login', async () => {
    window.history.replaceState({}, '', '/workspace/admin/overview');
    render(<AppRouter />);
    await waitFor(() => expect(window.location.pathname).toBe('/dang-nhap'));
    expect(await screen.findByTestId('login-view')).toBeInTheDocument();
  });

  it('keeps the shared login paths available during an authenticated admin session', async () => {
    window.localStorage.setItem('an-tam-admin-session', JSON.stringify(adminSession));
    vi.stubGlobal('fetch', vi.fn().mockResolvedValue(new Response(
      JSON.stringify({ user: adminSession.user }),
      { status: 200, headers: { 'Content-Type': 'application/json' } },
    )));
    window.history.replaceState({}, '', '/admin/login');
    render(<AppRouter />);

    expect(await screen.findByRole('heading', { name: 'Trang này không tồn tại' })).toBeInTheDocument();
    expect(window.location.pathname).toBe('/admin/login');

    act(() => navigate('/dang-nhap'));
    expect(await screen.findByTestId('login-view')).toBeTruthy();
    expect(window.location.pathname).toBe('/dang-nhap');

    act(() => navigate('/login'));
    expect(await screen.findByTestId('login-view')).toBeTruthy();
    expect(window.location.pathname).toBe('/login');
  });
});

describe('AppRouter receptionist isolation flow', () => {
  it('redirects patient home (/) to /workspace/receptionist/overview when logged in as receptionist', async () => {
    window.localStorage.setItem(
      'an-tam-auth-session',
      JSON.stringify(receptionistSession),
    );
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ user: receptionistSession.user }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      }),
    );
    vi.stubGlobal('fetch', fetchMock);
    window.history.replaceState({}, '', '/');
    render(<AppRouter />);
    await waitFor(() =>
      expect(window.location.pathname).toBe('/workspace/receptionist/overview'),
    );
  });

  it('redirects patient service catalog (/dich-vu) to /workspace/receptionist/overview when logged in as receptionist', async () => {
    window.localStorage.setItem(
      'an-tam-auth-session',
      JSON.stringify(receptionistSession),
    );
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ user: receptionistSession.user }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      }),
    );
    vi.stubGlobal('fetch', fetchMock);
    window.history.replaceState({}, '', '/dich-vu');
    render(<AppRouter />);
    await waitFor(() =>
      expect(window.location.pathname).toBe('/workspace/receptionist/overview'),
    );
  });

  it('redirects alias /receptionist to /workspace/receptionist/overview', async () => {
    window.localStorage.setItem(
      'an-tam-auth-session',
      JSON.stringify(receptionistSession),
    );
    const fetchMock = vi.fn().mockResolvedValue(
      new Response(JSON.stringify({ user: receptionistSession.user }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      }),
    );
    vi.stubGlobal('fetch', fetchMock);
    window.history.replaceState({}, '', '/receptionist');
    render(<AppRouter />);
    await waitFor(() =>
      expect(window.location.pathname).toBe('/workspace/receptionist/overview'),
    );
  });
});
