import { cleanup, fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { afterEach, expect, it, vi } from 'vitest';
import type { Requester } from '../../../services/catalog';
import { DoctorClinicalOrders } from './DoctorClinicalOrders';

const templates = [
  { id: 'diet', category: 'DIET', title: 'Ăn uống đa dạng', content: 'Dặn dò mẫu' },
  { id: 'maternal', category: 'MATERNAL_HEALTH', title: 'Ghi lại triệu chứng', content: 'Dặn dò theo dõi' },
];

afterEach(cleanup);

it('loads quick templates, retries a failed load and applies a template once', async () => {
  let templateRequests = 0;
  const existingItem = { id: 'existing', type: 'CARE_INSTRUCTION', title: 'Dặn dò riêng', description: 'Nội dung hiện có' };
  const followUpItem = { id: 'follow-up', type: 'APPOINTMENT', title: 'Lịch hẹn trong kế hoạch', description: 'Nội dung lịch hẹn' };
  let plan = { id: 'plan', status: 'DRAFT', title: 'Kế hoạch hiện tại', version: 1, items: [existingItem, followUpItem] };
  const request = vi.fn(async (path: string, options?: RequestInit) => {
    if (path === '/api/treatment-plans/templates') {
      if (++templateRequests === 1) throw new Error('Template request failed');
      return { data: templates };
    }
    if (path === '/api/treatment-plans/plan' && options?.method === 'PATCH') {
      const body = JSON.parse(String(options.body));
      plan = { ...plan, version: 2, items: body.items };
      return { data: plan };
    }
    if (path === '/api/treatment-plans?encounterId=encounter') return { data: [plan] };
    return { data: [], meta: { total: 0 } };
  });

  render(<DoctorClinicalOrders request={request as Requester} encounterId="encounter" patientId="patient" encounterState="IN_PROGRESS" />);
  const followUp = screen.getByRole('region', { name: 'Lịch hẹn tái khám tiếp theo' });
  expect(followUp.closest('.plans-column')).toBeNull();
  expect(screen.queryByText(followUpItem.title)).not.toBeInTheDocument();
  fireEvent.click(await screen.findByRole('button', { name: 'Sửa dặn dò Dặn dò riêng' }));
  const editDialog = await screen.findByRole('dialog', { name: 'Sửa dặn dò' });
  const titleInput = within(editDialog).getByRole('textbox', { name: 'Tiêu đề lời dặn' });
  expect(titleInput).toHaveValue(existingItem.title);
  fireEvent.change(titleInput, { target: { value: 'Dặn dò đã chỉnh sửa' } });
  fireEvent.click(within(editDialog).getByRole('button', { name: 'Lưu thay đổi' }));
  expect(await screen.findByText('Dặn dò đã chỉnh sửa')).toBeInTheDocument();
  expect(plan.items).toEqual([{ ...existingItem, title: 'Dặn dò đã chỉnh sửa' }, followUpItem]);

  const trigger = screen.getByRole('button', { name: 'Mẫu dặn dò' });
  expect(screen.getByRole('button', { name: 'Thêm dặn dò' })).toBeInTheDocument();
  expect(screen.queryByRole('menu')).not.toBeInTheDocument();
  fireEvent.click(trigger);
  const menu = await screen.findByRole('menu');
  fireEvent.click(await within(menu).findByRole('menuitem', { name: /Thử lại/ }));

  const choose = await within(menu).findByRole('menuitem', { name: 'Ăn uống đa dạng' });
  expect(within(menu).getByText('Chăm sóc mẹ')).toBeInTheDocument();
  fireEvent.click(choose);
  await waitFor(() => expect(trigger).toHaveAttribute('aria-expanded', 'false'));
  expect(await screen.findByText('Dặn dò mẫu')).toBeInTheDocument();
  expect(screen.getByText('Nội dung hiện có')).toBeInTheDocument();
  expect(screen.queryByText(/^#0[12]$/)).not.toBeInTheDocument();
  await waitFor(() => expect(trigger).not.toHaveClass('ant-btn-loading'));
  fireEvent.click(trigger);
  const added = await screen.findByRole('menuitem', { name: /Ăn uống đa dạng.*Đã thêm/ });
  expect(added).toHaveAttribute('aria-disabled', 'true');
  fireEvent.click(added);
  expect(request.mock.calls.filter(([, options]) => options?.method === 'PATCH')).toHaveLength(2);
});
