import { Component, lazy, Suspense, useEffect, useState, type ReactNode } from 'react';
import { ApiError } from '../services/api';
import { AuthSessionProvider, useAuthSession } from './AuthSessionProvider';
import { navigate, usePathname } from './navigation';
import { NotFoundPage } from '../shared/pages/NotFoundPage';
import { PortalLandingPage } from '../modules/patient/pages/PortalLandingPage';
import type { Role } from '../shared/components/navigation/PatientSidebar';

import { VnpayReturnPage } from '../modules/receptionist/pages/VnpayReturnPage';

import { ChatbotLauncher } from '../modules/patient/components/chatbot/ChatbotLauncher';

const AuthPage = lazy(() => import('../shared/pages/AuthPage').then(module => ({ default: module.AuthPage })));
const EmailVerificationPage = lazy(() => import('../modules/patient/components/EmailVerification').then(module => ({ default: module.EmailVerificationPage })));
const AdminWorkspacePage = lazy(() => import('../modules/admin/AdminWorkspacePage'));
const DoctorWorkspacePage = lazy(() => import('../modules/doctor/pages/DoctorWorkspacePage').then(module => ({ default: module.DoctorWorkspacePage })));
const ReceptionistWorkspacePage = lazy(() => import('../modules/receptionist/pages/ReceptionistWorkspacePage').then(module => ({ default: module.ReceptionistWorkspacePage })));
const NurseWorkspacePage = lazy(() => import('../modules/nurse/pages/NurseWorkspacePage').then(module => ({ default: module.NurseWorkspacePage })));
const ClinicManagerWorkspacePage = lazy(() => import('../modules/clinic-manager/pages/ClinicManagerWorkspacePage').then(module => ({ default: module.ClinicManagerWorkspacePage })));
const PatientPregnancyGuidePage = lazy(() => import('../modules/patient/pages/PatientPregnancyGuidePage').then(module => ({ default: module.PatientPregnancyGuidePage })));
const PatientProfilePage = lazy(() => import('../modules/patient/pages/PatientProfilePage').then(module => ({ default: module.PatientProfilePage })));
const PatientDoctorCatalogPage = lazy(() => import('../modules/patient/pages/PatientDoctorCatalogPage').then(module => ({ default: module.PatientDoctorCatalogPage })));
const PatientSpecialtyDetailPage = lazy(() => import('../modules/patient/pages/PatientSpecialtyDetailPage').then(module => ({ default: module.PatientSpecialtyDetailPage })));
const PatientServiceCatalogPage = lazy(() => import('../modules/patient/pages/PatientServiceCatalogPage').then(module => ({ default: module.PatientServiceCatalogPage })));
const PatientServiceDetailPage = lazy(() => import('../modules/patient/pages/PatientServiceDetailPage').then(module => ({ default: module.PatientServiceDetailPage })));
const PatientBookingPage = lazy(() => import('../modules/patient/pages/PatientBookingPage').then(module => ({ default: module.PatientBookingPage })));
const AppointmentDetailPage = lazy(() => import('../modules/patient/pages/PatientAppointmentsPage').then(module => ({ default: module.AppointmentDetailPage })));
const PatientAppointmentsPage = lazy(() => import('../modules/patient/pages/PatientAppointmentsPage').then(module => ({ default: module.PatientAppointmentsPage })));
const PatientAppointmentResultsPage = lazy(() => import('../modules/patient/pages/PatientAppointmentResultsPage').then(module => ({ default: module.PatientAppointmentResultsPage })));
const PatientNotificationsBillingPage = lazy(() => import('../modules/patient/pages/PatientNotificationsBillingPage').then(module => ({ default: module.PatientNotificationsBillingPage })));
const PredictionDemoPage = import.meta.env.DEV && import.meta.env.VITE_PREDICTION_DEMO === 'true'
  ? lazy(() => import('../modules/doctor/pages/PredictionDemoPage').then(module => ({ default: module.PredictionDemoPage })))
  : null;

function Redirect({ to }: { to: string }) {
  useEffect(() => navigate(to, { replace: true }), [to]);
  return null;
}
function homeForRole(role?: Role) {
  if (role === 'PATIENT') return '/';
  if (role === 'ADMIN') return '/workspace/admin/overview';
  if (role) return `/workspace/${role.toLowerCase()}/overview`;
  return '/dang-nhap';
}

function RouteLoading({ label }: { label: string }) {
  return (
    <main className="app-loading app-route-loading">
      <div className="app-route-loading-status" role="status">
        <span className="app-route-loading-ring" aria-hidden="true" />
        <span>{label}</span>
      </div>
    </main>
  );
}

class RouteErrorBoundary extends Component<{ children: ReactNode }, { failed: boolean }> {
  state = { failed: false };

  static getDerivedStateFromError() {
    return { failed: true };
  }

  render() {
    if (!this.state.failed) return this.props.children;
    return (
      <main className="app-loading" role="alert">
        <h1>Không thể mở trang</h1>
        <p>Hãy tải lại trang để thử kết nối lại.</p>
        <button type="button" onClick={() => window.location.reload()}>Tải lại trang</button>
      </main>
    );
  }
}

function Protected({ children }: { children: ReactNode }) {
  const auth = useAuthSession();
  if (auth.status === 'loading')
    return <RouteLoading label="Đang khôi phục phiên đăng nhập…" />;
  if (auth.status === 'anonymous') return <Redirect to="/dang-nhap" />;
  if (auth.user?.role !== 'PATIENT')
    return <Redirect to={homeForRole(auth.user?.role as Role)} />;
  return (
    <>
      {children}
      <ChatbotLauncher />
    </>
  );
}
function PatientProfileRequired({ children }: { children: ReactNode }) {
  const auth = useAuthSession();
  const [state, setState] = useState<
    'loading' | 'complete' | 'missing' | 'error'
  >('loading');

  useEffect(() => {
    let active = true;
    auth
      .request<{ data?: unknown }>('/api/patients/me')
      .then(() => {
        if (active) setState('complete');
      })
      .catch((reason) => {
        if (!active) return;
        if (reason instanceof ApiError && reason.statusCode === 404)
          setState('missing');
        else setState('error');
      });
    return () => {
      active = false;
    };
  }, [auth.request]);

  if (state === 'loading')
    return <RouteLoading label="Đang kiểm tra hồ sơ bệnh nhân…" />;
  if (state === 'missing') return <Redirect to="/ho-so/hoan-thien" />;
  if (state === 'error')
    return (
      <main className="app-loading" role="alert">
        <h1>Không thể kiểm tra hồ sơ</h1>
        <p>Vui lòng thử lại sau.</p>
      </main>
    );
  return <>{children}</>;
}
function WorkspaceProtected({
  role,
  children,
}: {
  role: Exclude<Role, 'PATIENT'>;
  children: ReactNode;
}) {
  const auth = useAuthSession();
  if (auth.status === 'loading')
    return <RouteLoading label="Đang khôi phục phiên đăng nhập…" />;
  if (auth.status === 'anonymous')
    return <Redirect to="/dang-nhap" />;
  if (auth.user?.role !== role)
    return (
      <main className="app-loading">
        <h1>403 - Không có quyền truy cập</h1>
        <p>Không thể truy cập workspace của vai trò này.</p>
        <button
          onClick={() =>
            navigate(homeForRole(auth.user?.role as Role), { replace: true })
          }
        >
          Quay lại workspace
        </button>
      </main>
    );
  return <>{children}</>;
}
function Routes() {
  const rawPath = usePathname();
  const path = (rawPath.split('?')[0].replace(/\/+$/, '') || '/').toLowerCase();
  const auth = useAuthSession();
  const isAdminPort =
    typeof window !== 'undefined' && window.location.port === '3001';
  useEffect(() => {
    if (
      typeof window !== 'undefined' &&
      window.location.hash === '#cam-nang-thai-ky'
    ) {
      navigate('/cam-nang-thai-ky', { replace: true });
    }
  }, []);

  if (path === '/vnpay/return') return <VnpayReturnPage />;

  if (path === '/demo/du-doan-sinh-non' && PredictionDemoPage)
    return <Suspense fallback={<RouteLoading label="Đang mở bản demo…" />}><PredictionDemoPage /></Suspense>;

  if (auth.status === 'loading')
    return <RouteLoading label="Đang khôi phục phiên đăng nhập…" />;
  if (auth.status === 'unavailable')
    return (
      <main className="app-loading" role="alert">
        <h1>Chưa kết nối được với máy chủ</h1>
        <p>Phiên đăng nhập đã được giữ lại.</p>
        <button type="button" onClick={auth.retrySession}>Thử lại</button>
      </main>
    );
  // Admin pages live under /workspace/admin; retired /admin/* pages are unavailable.
  if (path.startsWith('/admin/')) return <NotFoundPage />;
  if (path === '/dang-nhap' || path === '/login')
    return <AuthPage mode="login" />;
  if (path === '/quen-mat-khau' || path === '/forgot-password')
    return <AuthPage mode="forgot" />;
  if (path === '/reset-password' || path === '/dat-lai-mat-khau')
    return <AuthPage mode="reset" />;
  // 1. Phân quyền và cách ly Workspace độc lập cho Nhân viên y tế & Lễ tân:
  // Khi đã đăng nhập với vai trò không phải PATIENT (RECEPTIONIST, DOCTOR, NURSE, CLINIC_MANAGER, ADMIN),
  // toàn bộ phiên làm việc là độc lập, không cho phép truy cập hoặc quay lại Cổng Bệnh nhân (Portal).
  // Mọi điều hướng/back về trang bệnh nhân sẽ được chuyển ngay về Workspace tương ứng.
  if (
    auth.status === 'authenticated' &&
    auth.user?.role &&
    auth.user.role !== 'PATIENT'
  ) {
    const staffRole = auth.user.role as Role;
    const staffBase =
      staffRole === 'ADMIN'
        ? '/workspace/admin'
        : `/workspace/${staffRole.toLowerCase()}`;
    const isStaffRoute = path.startsWith(staffBase);
    const isAdminSpecial =
      staffRole === 'ADMIN' && (path.startsWith('/admin') || isAdminPort);
    const isReceptionistAlias =
      staffRole === 'RECEPTIONIST' &&
      (path === '/receptionist' ||
        path === '/tiep-don' ||
        path === '/ban-tiep-don');

    if (!isStaffRoute && !isAdminSpecial && !isReceptionistAlias) {
      return <Redirect to={homeForRole(staffRole)} />;
    }
  }

  // Tiện ích alias đường dẫn nhanh cho Bàn tiếp đón Lễ tân
  if (
    path === '/receptionist' ||
    path === '/tiep-don' ||
    path === '/ban-tiep-don'
  ) {
    if (auth.status === 'authenticated' && auth.user?.role === 'RECEPTIONIST') {
      return <Redirect to="/workspace/receptionist/overview" />;
    }
    if (auth.status === 'anonymous') {
      return (
        <Redirect to="/dang-nhap?redirect=/workspace/receptionist/overview" />
      );
    }
  }

  if (isAdminPort && path === '/') {
    if (auth.status === 'authenticated' && auth.user?.role === 'ADMIN')
      return <Redirect to="/workspace/admin/overview" />;
    return <Redirect to="/dang-nhap" />;
  }
  if (path === '/admin') {
    if (auth.status === 'authenticated' && auth.user?.role === 'ADMIN')
      return <Redirect to="/workspace/admin/overview" />;
    return <Redirect to="/dang-nhap" />;
  }
  if (path === '/dang-ky') {
    if (auth.status === 'authenticated')
      return <Redirect to={homeForRole(auth.user?.role as Role)} />;
    return <AuthPage mode="register" />;
  }
  if (
    path === '/cam-nang-thai-ky' ||
    (typeof window !== 'undefined' &&
      window.location.hash === '#cam-nang-thai-ky')
  )
    return <PatientPregnancyGuidePage />;
  if (path === '/') return <PortalLandingPage />;

  const workspaceMatch = path.match(/^\/workspace\/([^/]+)(?:\/.*)?$/);
  if (workspaceMatch) {
    const workspaceRole = workspaceMatch[1].toUpperCase();
    if (auth.status === 'anonymous') return <Redirect to="/dang-nhap" />;
    if (
      !['DOCTOR', 'RECEPTIONIST', 'NURSE', 'CLINIC_MANAGER', 'ADMIN'].includes(
        workspaceRole,
      )
    )
      return (
        <main className="app-loading">
          <h1>403 - Không có quyền truy cập</h1>
          <p>Workspace không hợp lệ.</p>
        </main>
      );
    const role = workspaceRole as Exclude<Role, 'PATIENT'>;
    if (role === 'ADMIN')
      return (
        <WorkspaceProtected role={role}>
          <AdminWorkspacePage />
        </WorkspaceProtected>
      );
    if (role === 'CLINIC_MANAGER')
      return (
        <WorkspaceProtected role={role}>
          <Suspense fallback={<RouteLoading label="Đang mở cổng quản lý phòng khám…" />}>
            <ClinicManagerWorkspacePage />
          </Suspense>
        </WorkspaceProtected>
      );
    if (role === 'DOCTOR')
      return (
        <WorkspaceProtected role={role}>
          <DoctorWorkspacePage />
        </WorkspaceProtected>
      );
    if (role === 'RECEPTIONIST')
      return (
        <WorkspaceProtected role={role}>
          <ReceptionistWorkspacePage />
        </WorkspaceProtected>
      );
    if (role === 'NURSE')
      return (
        <WorkspaceProtected role={role}>
          <NurseWorkspacePage />
        </WorkspaceProtected>
      );
    return <NotFoundPage />;
  }

  if (path === '/tong-quan') return <Redirect to="/" />;
  if (path === '/xac-minh-email') return <EmailVerificationPage />;
  if (path === '/ho-so/hoan-thien' || path === '/ho-so')
    return (
      <Protected>
        <PatientProfilePage />
      </Protected>
    );
  if (path === '/ho-so-kham' || path === '/lich-uong-thuoc')
    return <Redirect to="/lich-hen" />;
  const serviceDetailMatch = rawPath.match(/^\/dich-vu\/([^/]+)$/i);
  if (serviceDetailMatch)
    return (
      <PatientServiceDetailPage
        serviceId={decodeURIComponent(serviceDetailMatch[1])}
      />
    );
  const specialtyDetailMatch = rawPath.match(/^\/chuyen-khoa\/([^/]+)$/i);
  if (specialtyDetailMatch)
    return (
      <PatientSpecialtyDetailPage
        slug={decodeURIComponent(specialtyDetailMatch[1])}
      />
    );
  if (path === '/dich-vu') return <PatientServiceCatalogPage />;
  if (path === '/bac-si') return <PatientDoctorCatalogPage />;
  if (path === '/cam-nang-thai-ky') return <PatientPregnancyGuidePage />;
  if (path === '/dat-lich')
    return (
      <Protected>
        <PatientProfileRequired>
          <PatientBookingPage />
        </PatientProfileRequired>
      </Protected>
    );
  const appointmentDetailMatch = rawPath.match(/^\/lich-hen\/([^/]+)$/i);
  const appointmentResultsMatch = rawPath.match(/^\/lich-hen\/([^/]+)\/ket-qua$/i);
  if (appointmentResultsMatch)
    return (
      <Protected>
        <PatientProfileRequired>
          <PatientAppointmentResultsPage
            appointmentId={decodeURIComponent(appointmentResultsMatch[1])}
          />
        </PatientProfileRequired>
      </Protected>
    );
  if (appointmentDetailMatch)
    return (
      <Protected>
        <PatientProfileRequired>
          <AppointmentDetailPage
            appointmentId={decodeURIComponent(appointmentDetailMatch[1])}
          />
        </PatientProfileRequired>
      </Protected>
    );
  if (path === '/lich-hen')
    return (
      <Protected>
        <PatientProfileRequired>
          <PatientAppointmentsPage />
        </PatientProfileRequired>
      </Protected>
    );
  if (path === '/hang-doi') return <Redirect to="/lich-hen" />;
  if (path === '/thong-bao-hoa-don')
    return (
      <Protected>
        <PatientNotificationsBillingPage />
      </Protected>
    );
  return <NotFoundPage />;
}
export function AppRouter() {
  return (
    <AuthSessionProvider>
      <RouteErrorBoundary>
        <Suspense fallback={<RouteLoading label="Đang mở trang…" />}>
          <Routes />
        </Suspense>
      </RouteErrorBoundary>
    </AuthSessionProvider>
  );
}
