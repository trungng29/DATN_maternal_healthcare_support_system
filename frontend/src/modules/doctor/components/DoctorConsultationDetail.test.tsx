import {
  cleanup,
  fireEvent,
  render,
  screen,
  waitFor,
} from '@testing-library/react';
import { afterEach, expect, it, vi } from 'vitest';
import { DoctorConsultationDetail } from './DoctorConsultationDetail';

vi.mock('./DoctorClinicalResources', () => ({
  DoctorClinicalResources: () => null,
}));
vi.mock('./DoctorClinicalFiles', () => ({ DoctorClinicalFiles: () => null }));
vi.mock('./DoctorClinicalOrders', () => ({ DoctorClinicalOrders: () => null }));
vi.mock('./DoctorClinicalServiceOrders', () => ({
  DoctorClinicalServiceOrders: () => null,
}));
vi.mock('./MedicalReportModal', () => ({ MedicalReportModal: () => null }));
vi.mock('../../../shared/components/portal/ClinicalOrdersResultModal', () => ({
  ClinicalOrdersResultModal: () => null,
}));

const base = '/api/medical-records/encounters/encounter';
afterEach(cleanup);
function show(request: any, state = 'IN_PROGRESS') {
  return render(
    <DoctorConsultationDetail
      appointment={
        {
          id: 'appointment',
          encounterId: 'encounter',
          patientId: 'patient',
          status: 'IN_CLINICAL_CARE',
        } as any
      }
      encounter={{ id: 'encounter', patientId: 'patient', state, version: 3 }}
      allAppointments={[]}
      allEncounters={[]}
      doctor={null}
      request={request}
      stream={missingAvatar}
      onBack={vi.fn()}
      onReload={vi.fn()}
    />,
  );
}
const missingAvatar = async () => {
  throw new Error('Avatar unavailable');
};
function response(state = 'IN_PROGRESS', version = 3) {
  return { data: { id: 'encounter', patientId: 'patient', state, version } };
}
async function complete() {
  fireEvent.click(
    screen.getAllByRole('button', { name: /Hoàn tất ca khám/ })[0],
  );
  fireEvent.click(await screen.findByRole('button', { name: 'Hoàn tất' }));
}

it('shows the preterm tab only for a service that enables it', async () => {
  const request = vi.fn().mockImplementation(async (path: string) => path === `${base}/preterm-assessment`
    ? { data: { enabled: true, assessment: null, encounterVersion: 3 } }
    : path === base ? response() : { data: [] });
  show(request);
  expect(await screen.findByRole('tab', { name: /Dự đoán sinh non/ })).toBeInTheDocument();
});

it('hides the preterm tab for a service without the option', async () => {
  const request = vi.fn().mockImplementation(async (path: string) => path === `${base}/preterm-assessment`
    ? { data: { enabled: false, assessment: null, encounterVersion: 3 } }
    : path === base ? response() : { data: [] });
  show(request);
  await waitFor(() => expect(request).toHaveBeenCalledWith(`${base}/preterm-assessment`));
  expect(screen.queryByRole('tab', { name: /Dự đoán sinh non/ })).toBeNull();
});

it('keeps historical reports accessible when the service option is later disabled', async () => {
  const request = vi.fn().mockImplementation(async (path: string) => path === `${base}/preterm-assessment`
    ? { data: { enabled: false, encounterVersion: 3, assessment: { id: 'saved', createdAt: '2026-11-29T04:00:00Z', inputValues: {}, prediction: { score: 0.7 } } } }
    : path === base ? response('FINALIZED') : { data: [] });
  show(request, 'FINALIZED');
  fireEvent.click(await screen.findByRole('tab', { name: /Dự đoán sinh non/ }));
  expect(await screen.findByText('Điểm mô hình: 0.7000')).toBeInTheDocument();
  expect(screen.queryByRole('button', { name: 'Cập nhật đánh giá' })).toBeNull();
});

it('keeps completion available in review and generates the report only after finalizing', async () => {
  const request = vi.fn().mockImplementation(async (path: string, _options?: RequestInit) => {
    if (path === `${base}/finalize`) return response('FINALIZED', 4);
    if (path === base) return {
      data: {
        ...response('READY_FOR_REVIEW').data,
        orders: [
          { catalogServiceId: 'ultrasound', stageCode: 'ULTRASOUND', status: 'VERIFIED', resultNotes: 'Bình thường' },
          { catalogServiceId: 'glucose', stageCode: 'DIAGNOSTIC', status: 'PERFORMED' },
        ],
      },
    };
    if (path === '/api/catalog/services') return {
      data: [{ id: 'ultrasound', name: 'Siêu âm thai 2D' }],
    };
    if (path === '/api/catalog/services/glucose') return {
      data: { id: 'glucose', name: 'Nghiệm pháp dung nạp glucose (OGTT) thai kỳ' },
    };
    return { data: [] };
  });
  show(request, 'READY_FOR_REVIEW');
  await complete();
  await waitFor(() =>
    expect(request).toHaveBeenCalledWith(
      `${base}/finalize`,
      expect.objectContaining({ body: JSON.stringify({ expectedVersion: 3 }) }),
    ),
  );
  await waitFor(() =>
    expect(
      request.mock.calls.some(
        ([path]) => path === '/api/documents/encounter-reports',
      ),
    ).toBe(true),
  );
  const [finalizeIndex, reportIndex] = [
    `${base}/finalize`,
    '/api/documents/encounter-reports',
  ].map((endpoint) => request.mock.calls.findIndex(([path]) => path === endpoint));
  expect(reportIndex).toBeGreaterThan(finalizeIndex);
  const report = JSON.parse(request.mock.calls[reportIndex][1]?.body as string);
  expect(report.clinicalOrders).toEqual([
    { name: 'Siêu âm thai 2D', category: 'Siêu âm thai', status: 'VERIFIED' },
    { name: 'Nghiệm pháp dung nạp glucose (OGTT) thai kỳ', category: 'Cận lâm sàng', status: 'PERFORMED' },
  ]);
});

it('serializes autosaves and uses the refreshed version for the next clinical write', async () => {
  let version = 3;
  const request = vi
    .fn()
    .mockImplementation(async (path: string, options?: RequestInit) => {
      if (options?.method === 'POST') {
        expect(JSON.parse(options.body as string).expectedVersion).toBe(
          version,
        );
        version++;
        return { data: { id: 'item', version } };
      }
      return response('IN_PROGRESS', version);
    });
  show(request);
  fireEvent.change(screen.getByPlaceholderText('120/80'), {
    target: { value: '120/80' },
  });
  fireEvent.blur(screen.getByPlaceholderText('120/80'));
  await waitFor(() =>
    expect(request).toHaveBeenCalledWith(
      `${base}/vital-signs`,
      expect.objectContaining({
        body: JSON.stringify({
          systolic: 120,
          diastolic: 80,
          expectedVersion: 3,
        }),
      }),
    ),
  );
  const diagnosis = screen.getByPlaceholderText(/Nhập chẩn đoán lâm sàng/);
  fireEvent.change(diagnosis, { target: { value: 'Kiểm tra' } });
  fireEvent.blur(diagnosis);
  await waitFor(() =>
    expect(request).toHaveBeenCalledWith(
      `${base}/diagnoses`,
      expect.objectContaining({
        body: JSON.stringify({
          code: 'KCB',
          description: 'Kiểm tra',
          expectedVersion: 4,
        }),
      }),
    ),
  );
});

it('blocks further editing until a saved encounter can be refreshed', async () => {
  let reads = 0;
  const request = vi.fn().mockImplementation(async (path: string, options?: RequestInit) => {
    if (path === `${base}/preterm-assessment`) return { data: { enabled: false, assessment: null, encounterVersion: 3 } };
    if (options?.method === 'POST') return { data: { id: 'item', version: 4 } };
    if (path === base) {
      reads++;
      if (reads === 2) throw new Error('unavailable');
      return response('IN_PROGRESS', reads === 1 ? 3 : 4);
    }
    return { data: [] };
  });
  show(request);
  fireEvent.change(screen.getByPlaceholderText('120/80'), {
    target: { value: '120/80' },
  });
  fireEvent.blur(screen.getByPlaceholderText('120/80'));
  const retry = await screen.findByRole('button', { name: 'Tải lại hồ sơ' });
  expect(screen.getByPlaceholderText('120/80')).toBeDisabled();
  fireEvent.click(retry);
  await waitFor(() =>
    expect(screen.getByPlaceholderText('120/80')).toBeEnabled(),
  );
});

it('does not finalize or announce completion while required clinical results are pending', async () => {
  const request = vi.fn().mockImplementation(async (path: string) => {
    if (path === `${base}/ready-for-review`)
      throw new Error('REQUIRED_RESULTS_PENDING');
    if (path === base) return response();
    return { data: [] };
  });
  show(request);
  await complete();
  await waitFor(() =>
    expect(request).toHaveBeenCalledWith(
      `${base}/ready-for-review`,
      expect.anything(),
    ),
  );
  await screen.findByText('Còn kết quả bắt buộc chưa được xác minh.');
  expect(request.mock.calls.some(([path]) => path === `${base}/finalize`)).toBe(
    false,
  );
  expect(
    request.mock.calls.some(
      ([path]) => path === '/api/appointment/desk/broadcast',
    ),
  ).toBe(false);
});
