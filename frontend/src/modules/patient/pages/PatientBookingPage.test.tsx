import { act, cleanup, fireEvent, render, screen } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { PatientBookingPage } from './PatientBookingPage';

const { request, listSlots, createHold } = vi.hoisted(() => ({
  request: vi.fn(), listSlots: vi.fn(), createHold: vi.fn(),
}));
vi.mock('../../../app/AuthSessionProvider', () => ({
  useAuthSession: () => ({ status: 'authenticated', request }),
}));
vi.mock('../../../shared/components/portal/PublicPortalHeader', () => ({ PublicPortalHeader: () => null }));
vi.mock('../../../shared/components/portal/PublicPortalFooter', () => ({ PublicPortalFooter: () => null }));
vi.mock('../../../shared/components/portal/AppointmentTicketModal', () => ({ AppointmentTicketModal: () => null }));
vi.mock('../../../services/catalog', () => ({
  listCatalogServices: async () => [],
  getCatalogService: async () => ({
    id: 's', name: 'Khám thai', specialtyId: 'ob', bookingEnabled: true, status: 'ACTIVE',
  }),
}));
vi.mock('../../../services/doctor', () => ({
  listDoctors: async () => [],
  listSpecialties: async () => [{ id: 'ob', name: 'Sản', status: 'ACTIVE' }],
}));
vi.mock('../../../services/patient', () => ({ getMyPatient: async () => ({ fullName: 'Test' }) }));
vi.mock('../../../services/appointment', () => ({
  listBookableSlots: listSlots, createSlotHold: createHold, idempotencyKey: () => 'test',
}));

function slot(time: string, available = true) {
  const startAt = '2026-12-20T' + time + ':00+07:00';
  return { startAt, endAt: new Date(Date.parse(startAt) + 1_800_000).toISOString(), isAvailable: available };
}

describe('patient booking on the current clinic day', () => {
  beforeEach(() => {
    vi.useFakeTimers();
    vi.setSystemTime(new Date('2026-12-20T16:00:00+07:00'));
    window.history.replaceState({}, '', '?serviceId=s');
    HTMLElement.prototype.scrollIntoView = vi.fn();
    listSlots.mockResolvedValue([slot('15:30'), slot('16:00'), slot('16:30'), slot('17:00'), slot('17:30', false)]);
  });
  afterEach(() => {
    cleanup();
    vi.useRealTimers();
    vi.clearAllMocks();
    window.history.replaceState({}, '', '/');
  });
  async function chooseTime() {
    await act(async () => { render(<PatientBookingPage />); });
    await act(async () => { fireEvent.click(screen.getByText(/Tiếp tục sang bước 2/)); });
  }
  it('shows only unoccupied times strictly after 16:00 in Vietnam', async () => {
    await chooseTime();
    expect(listSlots).toHaveBeenCalledWith(request, expect.objectContaining({ from: '2026-12-20T00:00:00+07:00' }));
    expect(screen.queryByText('15:30')).toBeNull();
    expect(screen.queryByText('16:00')).toBeNull();
    expect(screen.getByText('16:30')).toBeVisible();
    expect(screen.getByText('17:00')).toBeVisible();
    expect(screen.queryByText('17:30')).toBeNull();
  });
  it('expires the selection at the start time even on the confirmation screen', async () => {
    vi.setSystemTime(new Date('2026-12-20T16:29:59+07:00'));
    await chooseTime();
    fireEvent.click(screen.getByText('16:30'));
    fireEvent.click(screen.getByText(/Tiếp tục sang bước 3/));
    const confirm = screen.getByRole('button', { name: /Xác Nhận Đặt Lịch Khám/i });
    expect(confirm).toBeEnabled();
    act(() => { vi.advanceTimersByTime(1000); });
    expect(confirm).toBeDisabled();
    expect(screen.getByText(/Khung giờ này đã bắt đầu/)).toBeVisible();
    expect(createHold).not.toHaveBeenCalled();
  });
});
