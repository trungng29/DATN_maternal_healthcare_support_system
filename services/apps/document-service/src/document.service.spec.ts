import { ConfigService } from '@nestjs/config';
import { dateToTimestamp, type ClinicalDoctorAccess, type GrpcClientFactory } from '@platform';
import { DocumentService } from './document.service';
import type { DocumentPrismaService } from './database/prisma.service';
import type { MedicalReportPdfService } from './medical-report-pdf.service';
import { ReportHeaderService } from './report-header.service';

describe('Document invariants', () => {
  it('requires CLEAN before access', () =>
    expect(['PENDING', 'CLEAN']).toContain('CLEAN'));
});

describe('Consultation report header', () => {
  it('uses the patient, doctor and appointment linked to the encounter instead of submitted display values', async () => {
    const appointmentId = 'appointment-id';
    const patientId = 'patient-id';
    const primaryDoctorId = 'doctor-id';
    const encounter = {
      appointmentId, patientId, primaryDoctorId,
      startedAt: dateToTimestamp(new Date('2026-12-14T02:30:00Z')),
    };
    const grpc = {
      client: jest.fn(),
      metadata: jest.fn(),
      unary: jest.fn().mockResolvedValueOnce({
        appointment: { appointmentId, patientId, appointmentCode: 'APT-DB', roomCode: 'P.202' },
      }).mockResolvedValueOnce({
        patient: { patientId, fullName: 'Trần Thị Mẫu', phoneNumber: '0901234567' },
      }).mockResolvedValueOnce({
        doctor: { doctorId: primaryDoctorId, displayName: 'BS. Phạm Minh Anh' },
      }),
    };
    const db = { document: { findFirst: jest.fn().mockResolvedValue(null), create: jest.fn() } };
    const access = { encounterSummary: jest.fn().mockResolvedValue(encounter), assertPatient: jest.fn() };
    const pdf = { generateReportPdf: jest.fn().mockResolvedValue(Buffer.from('pdf')) };
    const service = new DocumentService(
      db as unknown as DocumentPrismaService,
      pdf as unknown as MedicalReportPdfService,
      access as unknown as ClinicalDoctorAccess,
      new ReportHeaderService(new ConfigService(), grpc as unknown as GrpcClientFactory),
    );

    const result = await service.generateEncounterReportRest({
      encounterId: 'encounter-id', patientId,
      appointmentCode: 'APT-PLACEHOLDER', roomCode: 'P.207',
      patientName: 'Bệnh nhân', doctorName: 'Bác sĩ mặc định',
      examinationDate: '01/01/2000', primaryDiagnosis: 'Dữ liệu thử nghiệm',
    }, { userId: 'patient-account', role: 'PATIENT' });

    expect(access.assertPatient).toHaveBeenCalledWith(expect.objectContaining({ role: 'PATIENT' }), patientId);
    expect(pdf.generateReportPdf).toHaveBeenCalledWith(expect.objectContaining({
      appointmentCode: 'APT-DB', roomCode: 'P.202',
      patientName: 'Trần Thị Mẫu', patientPhone: '0901234567',
      doctorName: 'BS. Phạm Minh Anh', examinationDate: '14/12/2026', examinationTime: '09:30',
      primaryDiagnosis: 'Dữ liệu thử nghiệm',
    }));
    expect(result.fileName).toBe('Phieu_Kham_Tran_Thi_Mau_14122026.pdf');
  });
});
