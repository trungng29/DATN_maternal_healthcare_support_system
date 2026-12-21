import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it, vi, beforeEach } from 'vitest';
import { AdminDoctorsPage } from './AdminDoctorsPage';
import { AdminPatientsPage } from './AdminPatientsPage';
import { AdminFeedbackModal } from '../components/AdminFeedbackModal';
import * as adminDoctorsService from '../../../services/adminDoctors';
import * as adminPatientsService from '../../../services/adminPatients';
import { ApiError } from '../../../services/api';

const mockRequest = vi.fn();

vi.mock('../../../app/AuthSessionProvider', () => ({
  useAuthSession: () => ({
    request: mockRequest,
    user: { userId: 'admin-uuid-1', email: 'admin@test.local', role: 'ADMIN' },
  }),
}));

if (!window.matchMedia) {
  Object.defineProperty(window, 'matchMedia', {
    writable: true,
    value: (query: string) => ({
      matches: false,
      media: query,
      addListener: () => undefined,
      removeListener: () => undefined,
      addEventListener: () => undefined,
      removeEventListener: () => undefined,
      dispatchEvent: () => false,
    }),
  });
}

const mockDoctors: adminDoctorsService.DoctorItem[] = [
  {
    id: 'doc-uuid-001',
    accountId: 'acc-uuid-001',
    licenseNumber: 'VN-BS-998877',
    consultationRank: 'SPECIALIST_I',
    status: 'ACTIVE',
    version: 1,
    profile: {
      fullName: 'Trần Quốc Việt',
      professionalTitle: 'BS. CKI',
      biography: 'Bác sĩ chuyên sản phụ khoa với 12 năm kinh nghiệm.',
      practiceStartYear: 2012,
    },
    specialties: [
      { id: 'sp-01', code: 'OBGYN', name: 'Sản phụ khoa', isPrimary: true },
    ],
  },
];

const mockPatients: adminPatientsService.PatientItem[] = [
  {
    id: 'pat-uuid-001',
    fullName: 'Nguyễn Thị Bích Ngọc',
    phoneNumber: '0935112233',
    dateOfBirth: '1995-08-15',
    nationalId: '001295012345',
    address: '123 Cầu Giấy, Hà Nội',
    version: 1,
    emergencyContacts: [
      {
        id: 'ec-01',
        fullName: 'Nguyễn Văn Minh',
        relationship: 'Chồng',
        phoneNumber: '0988776655',
        isPrimary: true,
        priority: 1,
      },
    ],
  },
];

describe('AdminDoctorsPage', () => {
  beforeEach(() => {
    mockRequest.mockReset();
    mockRequest.mockImplementation((path: string) => {
      if (typeof path === 'string' && path.includes('/specialties')) {
        return Promise.resolve([
          {
            id: 'sp-01',
            code: 'OBGYN',
            name: 'Sản phụ khoa',
            status: 'ACTIVE',
          },
        ]);
      }
      if (typeof path === 'string' && path.includes('/consultation-ranks')) {
        return Promise.resolve([
          {
            id: 'rk-01',
            code: 'SPECIALIST_I',
            name: 'Bác sĩ CKI',
            status: 'ACTIVE',
          },
        ]);
      }
      if (typeof path === 'string' && path.includes('/doctors/')) {
        return Promise.resolve({ data: mockDoctors[0] });
      }
      if (typeof path === 'string' && path.startsWith('/api/doctors')) {
        return Promise.resolve({ data: mockDoctors });
      }
      return Promise.resolve([]);
    });
  });

  it('renders doctors table and toolbar correctly', async () => {
    render(<AdminDoctorsPage />);

    expect(await screen.findByText(/Trần Quốc Việt/)).toBeInTheDocument();
    expect(screen.getByText('VN-BS-998877')).toBeInTheDocument();
    expect(screen.getByText('Sản phụ khoa')).toBeInTheDocument();
    expect(screen.getByText('Thêm bác sĩ')).toBeInTheDocument();
  });

  it('opens drawer detail and shows doctor info and action buttons', async () => {
    render(<AdminDoctorsPage />);
    const nameEl = await screen.findByText(/Trần Quốc Việt/);
    await userEvent.click(nameEl);

    expect(
      await screen.findByText('Số chứng chỉ hành nghề'),
    ).toBeInTheDocument();
    expect(screen.getAllByText('Bác sĩ CKI').length).toBeGreaterThan(0);
    expect(screen.getByText('Giới thiệu / Tiểu sử')).toBeInTheDocument();
    expect(
      screen.getByRole('button', { name: /Chỉnh sửa/i }),
    ).toBeInTheDocument();
    expect(
      screen.getByRole('button', { name: /Xóa bác sĩ/i }),
    ).toBeInTheDocument();
  });

  it('disables the login and removes a doctor from the list after confirmation', async () => {
    let removed = false;
    mockRequest.mockImplementation((path: string, init?: RequestInit) => {
      if (path.includes('/specialties')) return Promise.resolve([]);
      if (path.includes('/consultation-ranks')) return Promise.resolve([]);
      if (path.startsWith('/auth/admin/users/acc-uuid-001') && init?.method === 'PATCH') {
        return Promise.resolve({ id: 'acc-uuid-001', status: 'DISABLED' });
      }
      if (path === '/auth/admin/users/acc-uuid-001') {
        return Promise.resolve({ id: 'acc-uuid-001', status: 'ACTIVE' });
      }
      if (path === '/api/doctors/doc-uuid-001' && init?.method === 'DELETE') {
        removed = true;
        return Promise.resolve({ data: { deleted: true } });
      }
      if (path === '/api/doctors/doc-uuid-001') return Promise.resolve({ data: mockDoctors[0] });
      if (path.startsWith('/api/doctors')) {
        return Promise.resolve({ data: removed ? [] : mockDoctors });
      }
      return Promise.resolve({});
    });
    render(<AdminDoctorsPage />);
    await userEvent.click(await screen.findByText(mockDoctors[0].profile.fullName));

    const deleteBtn = await screen.findByRole('button', {
      name: /Xóa bác sĩ/i,
    });
    expect(deleteBtn).toBeEnabled();
    await userEvent.click(deleteBtn);
    await userEvent.click(screen.getByRole('button', { name: 'Xóa' }));

    await waitFor(() => expect(removed).toBe(true));
    const calls = mockRequest.mock.calls;
    const disabled = calls.findIndex(([path, init]) => path.startsWith('/auth/admin/users/acc-uuid-001') && init?.method === 'PATCH');
    const deleted = calls.findIndex(([path, init]) => path === '/api/doctors/doc-uuid-001' && init?.method === 'DELETE');
    expect(disabled).toBeGreaterThan(-1);
    expect(deleted).toBeGreaterThan(disabled);
    expect(calls[deleted][1].headers['if-match']).toBe('1');
    await waitFor(() => expect(screen.queryByRole('row', { name: new RegExp(mockDoctors[0].profile.fullName) })).not.toBeInTheDocument());
  });

  it('restores the account status when the doctor has unfinished appointments', async () => {
    const statusUpdates: string[] = [];
    mockRequest.mockImplementation((path: string, init?: RequestInit) => {
      if (path.includes('/specialties') || path.includes('/consultation-ranks')) return Promise.resolve([]);
      if (path.startsWith('/auth/admin/users/acc-uuid-001') && init?.method === 'PATCH') {
        const status = JSON.parse(String(init.body)).status;
        statusUpdates.push(status);
        return Promise.resolve({ id: 'acc-uuid-001', status });
      }
      if (path === '/auth/admin/users/acc-uuid-001') return Promise.resolve({ id: 'acc-uuid-001', status: 'ACTIVE' });
      if (path === '/api/doctors/doc-uuid-001' && init?.method === 'DELETE') {
        return Promise.reject(new ApiError('Open appointments', 409, 'DOCTOR_HAS_OPEN_APPOINTMENTS'));
      }
      if (path === '/api/doctors/doc-uuid-001') return Promise.resolve({ data: mockDoctors[0] });
      if (path.startsWith('/api/doctors')) return Promise.resolve({ data: mockDoctors });
      return Promise.resolve({});
    });
    render(<AdminDoctorsPage />);
    await userEvent.click(await screen.findByText(mockDoctors[0].profile.fullName));
    await userEvent.click(await screen.findByRole('button', { name: /Xóa bác sĩ/i }));
    await userEvent.click(screen.getByRole('button', { name: 'Xóa' }));
    await waitFor(() => expect(statusUpdates).toEqual(['DISABLED', 'ACTIVE']));
    expect(await screen.findByText(/Hãy chuyển hoặc hủy các lịch hẹn/i)).toBeInTheDocument();
  });

  it('opens create doctor modal when clicking Thêm bác sĩ', async () => {
    render(<AdminDoctorsPage />);
    const addBtn = screen.getByRole('button', { name: /Thêm bác sĩ/i });
    await userEvent.click(addBtn);

    expect(await screen.findByText('Thêm bác sĩ mới')).toBeInTheDocument();
    expect(screen.getByText('Họ và tên bác sĩ')).toBeInTheDocument();
  });
});

describe('AdminPatientsPage', () => {
  const summary = {
    id: mockPatients[0].id,
    fullName: mockPatients[0].fullName,
    phoneNumberMasked: '******2233',
    nationalIdMasked: '********2345',
  };
  const searchInput = () => screen.getByPlaceholderText(/Tra cứu theo họ tên/);

  beforeEach(() => {
    mockRequest.mockReset();
    mockRequest.mockImplementation((path: string, options?: RequestInit) => {
      if (path === '/api/patients/search') {
        const params = JSON.parse(String(options?.body));
        const filtered = params.fullName || params.phoneNumber || params.nationalId;
        return Promise.resolve({
          data: {
            items: filtered ? mockPatients : [summary],
            total: filtered ? 1 : 11, page: params.page, limit: params.limit,
          },
        });
      }
      if (typeof path === 'string' && path.includes('/patients/')) {
        return Promise.resolve({ data: mockPatients[0] });
      }
      return Promise.resolve({});
    });
  });

  it('loads a masked first page without a filter and refreshes it on demand', async () => {
    render(<AdminPatientsPage />);

    expect(await screen.findByText(summary.fullName)).toBeInTheDocument();
    expect(screen.getByText(summary.phoneNumberMasked)).toBeInTheDocument();
    expect(screen.getByText(summary.nationalIdMasked)).toBeInTheDocument();
    expect(screen.getByText('Tổng cộng 11 bệnh nhân')).toBeInTheDocument();
    expect(screen.getByText('Thêm bệnh nhân')).toBeInTheDocument();
    expect(mockRequest).toHaveBeenCalledWith('/api/patients/search', {
      method: 'POST', body: JSON.stringify({ page: 1, limit: 10 }),
    });
    await userEvent.click(screen.getByRole('button', { name: /Làm mới/ }));
    await waitFor(() => expect(mockRequest).toHaveBeenCalledTimes(2));
  });

  it('paginates, resets to page one on search and restores the list on clear', async () => {
    render(<AdminPatientsPage />);
    await userEvent.click(await screen.findByText('2'));
    await waitFor(() => expect(mockRequest).toHaveBeenLastCalledWith('/api/patients/search', {
      method: 'POST', body: JSON.stringify({ page: 2, limit: 10 }),
    }));
    await userEvent.type(searchInput(), 'Ngọc{enter}');
    expect(await screen.findByText('Tổng cộng 1 bệnh nhân')).toBeInTheDocument();
    expect(mockRequest).toHaveBeenLastCalledWith('/api/patients/search', {
      method: 'POST', body: JSON.stringify({ page: 1, limit: 10, fullName: 'Ngọc' }),
    });
    expect(screen.getByText('0935112233')).toBeInTheDocument();
    expect(screen.getByText('001295012345')).toBeInTheDocument();
    await userEvent.clear(searchInput());
    expect(await screen.findByText(summary.phoneNumberMasked)).toBeInTheDocument();
    expect(screen.getByText('Tổng cộng 11 bệnh nhân')).toBeInTheDocument();
  });

  it('does not browse all patients when a partial number is entered', async () => {
    render(<AdminPatientsPage />);
    await screen.findByText(summary.fullName);
    await userEvent.type(searchInput(), '0935{enter}');
    expect(await screen.findByText(/Nhập ít nhất 2 ký tự/)).toBeInTheDocument();
    expect(mockRequest).toHaveBeenCalledTimes(1);
    await userEvent.click(screen.getByRole('button', { name: /Làm mới/ }));
    expect(await screen.findByText(summary.fullName)).toBeInTheDocument();
    expect(searchInput()).toHaveValue('');
  });

  it('distinguishes a failed request from an empty list and allows retry', async () => {
    mockRequest.mockRejectedValueOnce(new Error('Mất kết nối'));
    render(<AdminPatientsPage />);
    expect(await screen.findByText('Mất kết nối')).toBeInTheDocument();
    expect(screen.queryByText('Chưa có bệnh nhân.')).not.toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: /Làm mới/ }));
    expect(await screen.findByText(summary.fullName)).toBeInTheDocument();
    expect(screen.queryByText('Mất kết nối')).not.toBeInTheDocument();
  });

  it('fetches the full record before editing a masked row', async () => {
    render(<AdminPatientsPage />);
    await screen.findByText(summary.fullName);
    await userEvent.click(screen.getByRole('button', { name: 'edit' }));
    expect(await screen.findByDisplayValue(mockPatients[0].phoneNumber)).toBeInTheDocument();
    expect(screen.getByDisplayValue(mockPatients[0].nationalId!)).toBeInTheDocument();
    expect(screen.getByDisplayValue(mockPatients[0].address!)).toBeInTheDocument();
  });

  it('shows the linked account status returned by the auth service', async () => {
    const linked = {
      ...mockPatients[0],
      authAccountId: '11111111-1111-4111-8111-111111111111',
    };
    mockRequest.mockImplementation((path: string) => {
      if (path.startsWith('/api/patients/search')) {
        return Promise.resolve({ data: { items: [linked], total: 1, page: 1, limit: 10 } });
      }
      if (path.startsWith('/auth/admin/users?')) {
        return Promise.resolve({ items: [{ id: linked.authAccountId, email: 'linked@test.local', status: 'LOCKED' }], total: 1, page: 1, limit: 50 });
      }
      return Promise.resolve({ data: linked });
    });
    render(<AdminPatientsPage />);
    expect(await screen.findByText('linked@test.local')).toBeInTheDocument();
    expect(screen.getByText('Tạm khóa')).toBeInTheDocument();
    expect(mockRequest.mock.calls.some(([path]) => String(path).includes('ids=11111111-1111-4111-8111-111111111111'))).toBe(true);
  });

  it('opens drawer detail and shows emergency contact table', async () => {
    render(<AdminPatientsPage />);
    const nameEl = await screen.findByText('Nguyễn Thị Bích Ngọc');
    await userEvent.click(nameEl);

    expect(
      await screen.findByText('Người liên hệ khẩn cấp'),
    ).toBeInTheDocument();
    expect(
      screen.getAllByText('Nguyễn Văn Minh').length,
    ).toBeGreaterThanOrEqual(1);
    expect(screen.getAllByText('Chồng').length).toBeGreaterThanOrEqual(1);
    expect(
      screen.getByRole('button', { name: /Chỉnh sửa/i }),
    ).toBeInTheDocument();
    expect(
      screen.getByRole('button', { name: /Xóa hồ sơ \(chưa hỗ trợ\)/i }),
    ).toBeInTheDocument();
  });

  it('disables patient deletion when the API has no delete endpoint', async () => {
    render(<AdminPatientsPage />);
    const nameEl = await screen.findByText('Nguyễn Thị Bích Ngọc');
    await userEvent.click(nameEl);

    const deleteBtn = await screen.findByRole('button', { name: /Xóa hồ sơ \(chưa hỗ trợ\)/i });
    expect(deleteBtn).toBeDisabled();
  });
});

describe('AdminFeedbackModal', () => {
  it('renders success feedback stroke modal and auto-dismisses', async () => {
    const handleClose = vi.fn();
    render(
      <AdminFeedbackModal
        feedback={{
          open: true,
          type: 'success',
          title: 'Cập nhật thành công!',
          description: 'Thông tin đã được lưu.',
        }}
        onClose={handleClose}
      />,
    );

    expect(screen.getByText('Cập nhật thành công!')).toBeInTheDocument();
    expect(screen.getByText('Thông tin đã được lưu.')).toBeInTheDocument();

    await waitFor(
      () => {
        expect(handleClose).toHaveBeenCalled();
      },
      { timeout: 2500 },
    );
  });

  it('keeps error feedback dismissible by the user', async () => {
    const handleClose = vi.fn();
    render(
      <AdminFeedbackModal
        feedback={{
          open: true,
          type: 'error',
          title: 'Cập nhật thất bại!',
          description: 'Có lỗi xảy ra.',
        }}
        onClose={handleClose}
      />,
    );

    expect(screen.getByText('Cập nhật thất bại!')).toBeInTheDocument();
    expect(screen.getByText('Có lỗi xảy ra.')).toBeInTheDocument();
    await userEvent.click(screen.getByRole('button', { name: 'Đóng' }));
    expect(handleClose).toHaveBeenCalledOnce();
  });
});
