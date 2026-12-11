import { AppointmentDomainService } from './appointment.service';

describe('appointment doctor scope', () => {
  const findMany = jest.fn();
  const findUnique = jest.fn();
  const doctorByAccount = jest.fn();
  const patientIdentity = jest.fn();
  const readPatientAvatar = jest.fn();
  const findHolds = jest.fn();
  const service = new AppointmentDomainService(
    { appointment: { findMany, findUnique }, slotHold: { findMany: findHolds } } as any,
    { doctorByAccount, patientIdentity, readPatientAvatar } as any,
    { publish: jest.fn() } as any,
  );
  const doctor = { role: 'DOCTOR', userId: 'account-id' } as any;
  beforeEach(() => {
    jest.resetAllMocks();
    doctorByAccount.mockResolvedValue({ found: true, doctorId: 'doctor-id' });
    findMany.mockResolvedValue([]);
  });

  it('forces the mapped doctor on the list query', async () => {
    await service.list({}, doctor);
    expect(findMany.mock.calls[0][0].where.assignedDoctorId).toBe('doctor-id');
  });

  it('rejects a different requested doctor', async () => {
    await expect(
      service.list({ doctorId: 'other-doctor' }, doctor),
    ).rejects.toThrow();
    expect(findMany).not.toHaveBeenCalled();
  });

  it('reads the stored avatar for the assigned appointment patient', async () => {
    findUnique.mockResolvedValue({ assignedDoctorId: 'doctor-id', patientId: 'patient-id' });
    const content = Buffer.from('avatar');
    readPatientAvatar.mockResolvedValue({ content });

    await expect(service.getPatientAvatar('appointment-code', doctor)).resolves.toBe(content);
    expect(readPatientAvatar).toHaveBeenCalledWith(
      'patient-id',
      expect.objectContaining({ actorAccountId: 'account-id' }),
    );
  });

  it('does not read avatars for another doctor or a non-doctor', async () => {
    findUnique.mockResolvedValue({ assignedDoctorId: 'other-doctor', patientId: 'patient-id' });

    await expect(service.getPatientAvatar('appointment-code', doctor)).rejects.toThrow('Not found');
    await expect(service.getPatientAvatar('appointment-code', { ...doctor, role: 'RECEPTIONIST' })).rejects.toThrow('Doctor only');
    expect(readPatientAvatar).not.toHaveBeenCalled();
  });

  it('returns an avatar-not-found error when no image has been uploaded', async () => {
    findUnique.mockResolvedValue({ assignedDoctorId: 'doctor-id', patientId: 'patient-id' });
    readPatientAvatar.mockResolvedValue({ content: Buffer.alloc(0) });
    await expect(service.getPatientAvatar('appointment-code', doctor)).rejects.toThrow('Patient avatar not found');
  });

  it('loads only the minimal patient name for rows already scoped to the doctor', async () => {
    findMany.mockResolvedValue([
      {
        id: 'appointment',
        patientId: 'patient',
        availabilityVersion: 1,
        baseAmountMinor: 0,
        rankSurchargeAmountMinor: 0,
        estimatedTotalMinor: 0,
      },
    ]);
    patientIdentity.mockResolvedValue({
      patient: { fullName: 'Bệnh nhân A', nationalIdLast4: '1234' },
    });
    const result = await service.list({}, doctor);
    expect(patientIdentity).toHaveBeenCalledWith(
      'patient',
      expect.objectContaining({ actorAccountId: 'account-id' }),
    );
    expect(result.items[0]).toEqual(
      expect.objectContaining({ patientName: 'Bệnh nhân A' }),
    );
    expect(result.items[0]).not.toHaveProperty('nationalIdLast4');
  });

  it('limits occupancy to the mapped doctor and exposes only interval times', async () => {
    const times = {
      startAt: new Date('2026-01-01T01:00:00Z'),
      endAt: new Date('2026-01-01T02:00:00Z'),
    };
    findMany.mockResolvedValue([times]);
    findHolds.mockResolvedValue([]);
    const result = await service.doctorOccupancy(
      { from: '2026-01-01T00:00:00Z', to: '2026-01-02T00:00:00Z' },
      doctor,
    );
    expect(findMany.mock.calls[0][0].where.assignedDoctorId).toBe('doctor-id');
    expect(findHolds.mock.calls[0][0].where.doctorId).toBe('doctor-id');
    expect(result.data).toEqual([times]);
  });
});
