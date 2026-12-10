import type { PublicAuthContext } from '@platform';
import type { CreateHoldDto, SlotQueryDto } from './dto';
import { AppointmentDomainService } from './appointment.service';

describe('online booking notice', () => {
  const now = new Date('2026-12-10T09:00:00+07:00');
  const appointmentStart = '2026-12-10T13:00:00+07:00';
  const patient = { role: 'PATIENT', userId: 'patient-account' } as PublicAuthContext;
  const staff = { role: 'RECEPTIONIST', userId: 'receptionist-account' } as PublicAuthContext;
  const doctor = {
    doctorId: 'doctor-1',
    status: 'DOCTOR_OPERATIONAL_STATUS_ACTIVE',
    specialtyIds: ['obstetrics'],
    consultationRankCode: 'BASIC',
  };
  const query = {
    serviceId: 'service-1',
    from: '2026-12-10T00:00:00+07:00',
    to: '2026-12-11T00:00:00+07:00',
  };
  const holdRequest: CreateHoldDto = {
    patientId: 'patient-1',
    serviceId: 'service-1',
    selectionMode: 'DOCTOR',
    requestedDoctorId: 'doctor-1',
    startAt: appointmentStart,
    endAt: '2026-12-10T13:30:00+07:00',
  };

  function setup() {
    const savedHold = { id: 'hold-1', status: 'ACTIVE' };
    const idempotency = { findUnique: jest.fn().mockResolvedValue(null), create: jest.fn() };
    const tx = {
      appointment: { count: jest.fn().mockResolvedValue(0) },
      slotHold: { count: jest.fn().mockResolvedValue(0), updateMany: jest.fn(), create: jest.fn().mockResolvedValue(savedHold) },
      appointmentIdempotencyRecord: idempotency,
    };
    const db = { ...tx, $transaction: jest.fn((operation) => operation(tx)) };
    const deps = {
      offering: jest.fn().mockResolvedValue({ offering: { requiredSpecialtyId: 'obstetrics' } }),
      doctorEligibility: jest.fn().mockResolvedValue({ doctor }),
      eligibleDoctors: jest.fn().mockResolvedValue({ doctors: [doctor] }),
      patientEligibility: jest.fn().mockResolvedValue({ patientId: 'patient-1', eligibleForBooking: true, callerOwnsPatient: true }),
      doctorAvailability: jest.fn().mockResolvedValue({ availableIntervals: [{
        startAt: { seconds: Date.parse('2026-12-10T12:30:00+07:00') / 1000 },
        endAt: { seconds: Date.parse('2026-12-10T14:00:00+07:00') / 1000 },
        slotDurationMinutes: 30,
      }] }),
    };
    const service = new AppointmentDomainService(db as any, deps as any, {} as any);
    return { service, db };
  }

  beforeEach(() => jest.useFakeTimers({ now }));
  afterEach(() => jest.useRealTimers());

  it.each(['DOCTOR', 'RANK'] as const)('shows eligible same-day slots for %s at their original times', async (selectionMode) => {
    const { service } = setup();
    const slots: SlotQueryDto = { ...query, selectionMode, doctorId: selectionMode === 'DOCTOR' ? doctor.doctorId : undefined };
    const response = await service.listBookableSlots(slots, patient);

    expect(response.items.map(slot => slot.startAt.toISOString())).toEqual([
      '2026-12-10T06:00:00.000Z',
      '2026-12-10T06:30:00.000Z',
    ]);
  });

  it('rejects a hold that is less than four hours away', async () => {
    const { service, db } = setup();
    jest.setSystemTime(now.getTime() + 1);

    await expect(service.createHold({ ...holdRequest }, patient, 'too-soon')).rejects.toMatchObject({ code: 'BOOKING_NOTICE_REQUIRED' });
    expect(db.$transaction).not.toHaveBeenCalled();
  });

  it('allows the four-hour boundary and preserves an identical hold retry', async () => {
    const { service, db } = setup();
    const first = await service.createHold({ ...holdRequest }, patient, 'valid-hold');
    const record = db.appointmentIdempotencyRecord.create.mock.calls[0][0].data;
    db.appointmentIdempotencyRecord.findUnique.mockResolvedValue(record);
    jest.setSystemTime(now.getTime() + 1);

    await expect(service.createHold({ ...holdRequest }, patient, 'valid-hold')).resolves.toEqual(first);
    expect(db.slotHold.create).toHaveBeenCalledTimes(1);
  });

  it('keeps near-term slots available for staff scheduling', async () => {
    const { service } = setup();
    const result = await service.listBookableSlots({ ...query, selectionMode: 'DOCTOR', doctorId: doctor.doctorId }, staff);
    expect(result.items[0].startAt).toEqual(new Date('2026-12-10T12:30:00+07:00'));
    await expect(service.createHold({ ...holdRequest, startAt: '2026-12-10T12:30:00+07:00', endAt: appointmentStart }, staff, 'staff-hold'))
      .resolves.toMatchObject({ id: 'hold-1' });
  });
});
