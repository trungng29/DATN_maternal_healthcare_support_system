import { getCatalogService, listCatalogServices, type Requester } from './catalog';

interface ClinicalOrder {
  catalogServiceId?: string;
  catalogServiceName?: string;
  serviceName?: string;
  testName?: string;
  category?: string;
  stageCode?: string;
  status?: string;
  structuredResult?: { fileId?: string; fileName?: string; fileUrl?: string };
}

export function clinicalOrderName(order: ClinicalOrder, catalogName?: string) {
  return catalogName || order.catalogServiceName || order.serviceName || order.testName || 'Dịch vụ cận lâm sàng';
}

export function clinicalOrderCategory(order: ClinicalOrder) {
  switch (order.stageCode) {
    case 'ULTRASOUND': return 'Siêu âm thai';
    case 'LAB_TEST': return 'Xét nghiệm / Sàng lọc';
    default: return order.stageCode ? 'Cận lâm sàng' : order.category || 'Cận lâm sàng';
  }
}

export async function buildReportClinicalOrders(
  request: Requester,
  input: unknown,
): Promise<NonNullable<MedicalReportPayload['clinicalOrders']>> {
  const orders: ClinicalOrder[] = Array.isArray(input) ? input : [];
  if (!orders.length) return [];

  const ids = [...new Set(orders.flatMap((order) => order.catalogServiceId ? [order.catalogServiceId] : []))];
  const catalog = ids.length ? await listCatalogServices(request).catch(() => []) : [];
  const names = new Map(catalog.map((service) => [service.id, service.name || service.displayName]));
  await Promise.all(ids.filter((id) => !names.get(id)).map(async (id) => {
    const service = await getCatalogService(request, id).catch(() => undefined);
    if (service) names.set(id, service.name || service.displayName);
  }));

  return orders.map((order) => {
    const result = order.structuredResult;
    const hasFile = Boolean(result?.fileId || result?.fileName || result?.fileUrl);
    return {
      name: clinicalOrderName(order, names.get(order.catalogServiceId)),
      category: clinicalOrderCategory(order),
      status: hasFile && order.status !== 'CANCELLED' ? 'RESULT_AVAILABLE' : order.status,
    };
  });
}

export interface MedicalReportPayload {
  appointmentCode: string;
  encounterId: string;
  patientId: string;
  roomCode?: string;
  roomName?: string;
  examinationDate: string;
  examinationTime?: string;

  // Patient Demographics
  patientName: string;
  patientDob?: string;
  patientAge?: number | string;
  patientPhone?: string;
  patientNationalId?: string;
  patientAddress?: string;
  emergencyContact?: string;
  pregnancyWeek?: string;

  // Vitals
  vitals?: {
    bloodPressure?: string;
    heartRate?: string;
    temperature?: string;
    weight?: string;
    height?: string;
    bmi?: string;
  };

  // Clinical Diagnosis
  chiefComplaint?: string;
  clinicalExamination?: string;
  primaryDiagnosis: string;
  doctorNotes?: string;

  // Paraclinical orders
  clinicalOrders?: Array<{
    name: string;
    category?: string;
    result?: string;
    status?: string;
  }>;

  // Prescriptions
  prescriptions?: Array<{
    name: string;
    strength?: string;
    quantity: number | string;
    unit?: string;
    dosage?: string;
    frequency?: string;
    instruction?: string;
  }>;

  // Care Advice & Treatment Plan
  careAdvice?: Array<{
    category?: string;
    title: string;
    description: string;
  }>;

  // Follow-up
  followUpDate?: string;
  followUpRelative?: string;

  // Doctor
  doctorName: string;
  finalizedAt?: string;
}

export interface GeneratedReportResult {
  documentId: string;
  version: number;
  fileName: string;
  mediaType: string;
  sizeBytes: number;
  viewUrl: string;
  downloadUrl: string;
  generatedAt: string;
}

export async function generateEncounterReport(
  request: Requester,
  payload: MedicalReportPayload
): Promise<GeneratedReportResult> {
  const res = await request<GeneratedReportResult | { data: GeneratedReportResult }>(
    '/api/documents/encounter-reports',
    {
      method: 'POST',
      body: JSON.stringify(payload),
    }
  );
  return (res as any)?.data || res;
}

export async function getEncounterReport(
  request: Requester,
  encounterId: string
): Promise<GeneratedReportResult | null> {
  try {
    const res = await request<{ success: boolean; data: GeneratedReportResult }>(
      `/api/documents/encounter-reports/${encodeURIComponent(encounterId)}`
    );
    if (!res || !res.data) return null;
    return res.data;
  } catch (err) {
    return null;
  }
}
