import { DoctorDomainService } from './doctor.service';

describe('availability at booking shift boundaries', () => {
  const workDate = '2026-12-11';
  const at = (time: string) => new Date(`${workDate}T${time}:00+07:00`);
  const morning = { id: 'morning', dayOfWeek: 5, startTime: '07:00:00', endTime: '12:00:00', slotDurationMinutes: 30, effectiveFrom: new Date('2026-12-01') };
  const afternoon = { ...morning, id: 'afternoon', startTime: '13:00:00', endTime: '18:00:00' };

  function setup() {
    const service = Object.create(DoctorDomainService.prototype) as DoctorDomainService;
    Object.assign(service, { prisma: {
      doctor: { findUnique: jest.fn().mockResolvedValue({ version: 1 }) },
      doctorSchedule: { findMany: jest.fn().mockResolvedValue([morning, afternoon]) },
      doctorAvailability: { findMany: jest.fn().mockResolvedValue([]) },
    } });
    return service;
  }

  it('keeps appointments within the published shift hours', async () => {
    const service = setup();
    const from = at('00:00');
    const to = at('23:59');
    const publicAvailability = await service.listAvailability(
      'doctor', { from: from.toISOString(), to: to.toISOString() }, { userId: '', role: 'ADMIN' },
    );
    expect(publicAvailability.data.intervals.map(({ startAt, endAt }) => [startAt, endAt])).toEqual([
      [at('07:00'), at('12:00')], [at('13:00'), at('18:00')],
    ]);
    const booking = await service.getInternalAvailability('doctor', from, to);
    expect(booking.intervals.map(({ startAt, endAt }) => [startAt, endAt])).toEqual([
      [at('07:00'), at('12:00')], [at('13:00'), at('18:00')],
    ]);
    for (const [start, end] of [['11:30', '12:00'], ['17:30', '18:00']]) {
      const singleSlot = await service.getInternalAvailability('doctor', at(start), at(end));
      expect(singleSlot.intervals).toEqual([expect.objectContaining({ startAt: at(start), endAt: at(end) })]);
    }
    for (const [start, end] of [['12:00', '12:30'], ['12:30', '13:00'], ['18:00', '18:30']]) {
      const singleSlot = await service.getInternalAvailability('doctor', at(start), at(end));
      expect(singleSlot.intervals).toHaveLength(0);
    }
  });

});
