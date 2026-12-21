import { ForbiddenException } from '@nestjs/common';
import type { PatientAuthRole } from '../auth/auth-context';
import type { PatientDatabaseService } from '../database/patient-database.service';
import type { NationalIdCryptoService } from '../security/national-id-crypto.service';
import { PatientsService } from './patients.service';

const actor = (role: PatientAuthRole) => ({
  role,
  userId: 'user',
  tokenId: 'token',
});

function setup() {
  const patient = {
    id: 'patient',
    fullName: 'Nguyễn An',
    authAccountId: null,
    phoneNumber: '+84901234567',
    dateOfBirth: new Date('1995-01-01'),
    nationalIdCiphertext: 'encrypted',
  };
  const tx = {
    patient: {
      findMany: jest.fn(async () => [patient]),
      count: jest.fn(async () => 11),
    },
    patientAuditLog: { create: jest.fn() },
  };
  const db = {
    $transaction: jest.fn((run: (client: typeof tx) => unknown) => run(tx)),
  };
  const crypto = {
    maskCiphertext: () => '********1234',
    decrypt: jest.fn(() => '123456781234'),
  };
  const service = new PatientsService(
    db as unknown as PatientDatabaseService,
    crypto as unknown as NationalIdCryptoService,
  );
  return { service, db, tx, crypto };
}

describe('patient directory', () => {
  it('pages admin results, masks identifiers and records the listing', async () => {
    const { service, tx, crypto } = setup();
    const result = await service.search(
      { page: 2, limit: 10 },
      actor('ADMIN'),
      'req',
    );
    expect(tx.patient.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: {},
        skip: 10,
        take: 10,
        orderBy: [{ updatedAt: 'desc' }, { id: 'asc' }],
      }),
    );
    expect(result).toEqual({
      total: 11,
      page: 2,
      limit: 10,
      items: [
        {
          id: 'patient',
          fullName: 'Nguyễn An',
          authAccountId: null,
          phoneNumberMasked: '********4567',
          nationalIdMasked: '********1234',
        },
      ],
    });
    expect(crypto.decrypt).not.toHaveBeenCalled();
    expect(tx.patientAuditLog.create).toHaveBeenCalledWith({
      data: expect.objectContaining({
        actorRole: 'ADMIN',
        requestId: 'req',
        metadata: { searchType: ['ADMIN_LIST'], resultCount: 11 },
      }),
    });
  });

  it.each(['RECEPTIONIST', 'CLINIC_MANAGER'] as const)(
    'still requires a filter for %s and keeps filtered search working',
    async (role) => {
      const { service, db, tx } = setup();
      const page = { page: 1, limit: 10 };
      await expect(
        service.search(page, actor(role), 'req'),
      ).rejects.toMatchObject({ code: 'SEARCH_FILTER_REQUIRED' });
      expect(db.$transaction).not.toHaveBeenCalled();
      const result = await service.search(
        { ...page, phoneNumber: '0901234567' },
        actor(role),
        'req',
      );
      expect(tx.patient.count).toHaveBeenCalledWith({
        where: { AND: [{ phoneNumber: '+84901234567' }] },
      });
      expect(result.items[0]).toMatchObject({
        phoneNumber: '+84901234567',
        nationalId: '123456781234',
      });
    },
  );

  it.each(['DOCTOR', 'NURSE', 'PATIENT'] as const)(
    'denies listing for %s',
    async (role) => {
      const { service, db } = setup();
      await expect(
        service.search({ page: 1, limit: 10 }, actor(role), 'req'),
      ).rejects.toBeInstanceOf(ForbiddenException);
      expect(db.$transaction).not.toHaveBeenCalled();
    },
  );
});
