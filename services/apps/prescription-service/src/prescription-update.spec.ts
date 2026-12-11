import { ConflictException } from '@nestjs/common';
import { PrescriptionStatus } from '../../../generated/prescription-client';
import { PrescriptionController } from './prescription.controller';
import { PrescriptionService } from './prescription.service';

describe('prescription draft updates', () => {
  it('allows an assigned doctor to clear the last draft item and keeps the empty draft unissuable', async () => {
    const item = { medicationName: 'Thuốc mẫu' };
    const draft = {
      id: 'p',
      encounterId: 'encounter',
      patientId: 'patient',
      version: 2,
      status: PrescriptionStatus.DRAFT,
      items: [item],
    };
    const tx = {
      prescription: {
        findUnique: jest.fn().mockResolvedValue(draft),
        updateMany: jest.fn().mockResolvedValue({ count: 1 }),
        findUniqueOrThrow: jest.fn().mockResolvedValue({ ...draft, version: 3, items: [] }),
      },
      prescriptionItem: { deleteMany: jest.fn(), createMany: jest.fn() },
    };
    const service = new PrescriptionService({
      ...tx,
      $transaction: (callback: (client: typeof tx) => unknown) => callback(tx),
    } as any);
    const access = {
      assertEncounter: jest.fn().mockResolvedValue({ state: 'IN_PROGRESS' }),
    };
    const controller = new PrescriptionController(service, access as any);
    const doctor = { role: 'DOCTOR', userId: 'doctor' } as any;

    await expect(controller.updatePrescriptionDraft('p', { version: 2, items: [] }, doctor))
      .resolves.toMatchObject({ data: { status: 'DRAFT', version: 3, items: [] } });
    expect(access.assertEncounter).toHaveBeenCalledWith(doctor, 'encounter', 'patient');
    expect(tx.prescriptionItem.deleteMany).toHaveBeenCalledWith({ where: { prescriptionId: 'p' } });
    expect(tx.prescriptionItem.createMany).not.toHaveBeenCalled();

    tx.prescription.findUnique.mockResolvedValue({ ...draft, version: 3, items: [] });
    tx.prescription.updateMany.mockClear();
    await expect(service.issueRest('p', { version: 3 })).rejects.toThrow('PRESCRIPTION_ITEMS_REQUIRED');
    await expect(service.command('p', 3, PrescriptionStatus.ISSUED)).rejects.toThrow('INVALID_STATE');
    expect(tx.prescription.updateMany).not.toHaveBeenCalled();
  });

  it('rejects an internal issue request if the draft changes after the items were checked', async () => {
    const prescription = {
      findUnique: jest.fn().mockResolvedValue({
        id: 'p',
        version: 2,
        status: PrescriptionStatus.DRAFT,
        items: [{ medicationName: 'Thuốc mẫu' }],
      }),
      updateMany: jest.fn().mockResolvedValue({ count: 0 }),
    };
    const service = new PrescriptionService({ prescription } as any);

    await expect(service.command('p', 2, PrescriptionStatus.ISSUED)).rejects.toThrow('VERSION_CONFLICT');
    expect(prescription.updateMany).toHaveBeenCalledWith(
      expect.objectContaining({ where: { id: 'p', version: 2, status: 'DRAFT' } }),
    );
  });

  it('does not replace items when the version was concurrently changed', async () => {
    const tx = {
      prescription: {
        findUnique: jest
          .fn()
          .mockResolvedValue({ id: 'p', version: 2, status: 'DRAFT' }),
        updateMany: jest.fn().mockResolvedValue({ count: 0 }),
      },
      prescriptionItem: { deleteMany: jest.fn(), createMany: jest.fn() },
    };
    const service = new PrescriptionService({
      $transaction: (fn: any) => fn(tx),
    } as any);
    await expect(
      service.updateRest('p', {
        version: 2,
        items: [{ medicationName: 'Thuốc' }],
      }),
    ).rejects.toBeInstanceOf(ConflictException);
    expect(tx.prescriptionItem.deleteMany).not.toHaveBeenCalled();
  });
});
