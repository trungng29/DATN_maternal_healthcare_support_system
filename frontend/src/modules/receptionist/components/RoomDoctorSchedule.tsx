import { Button } from 'antd';
import type { DeskAppointment } from '../../../services/receptionDesk';
import type { DoctorInterval } from '../../../services/doctor';
import { clinicTime } from '../utils/appointmentMeta';

export interface RoomDoctorShift extends DoctorInterval {
  doctorId: string;
  doctorName: string;
}

interface Props {
  title: string;
  shifts: RoomDoctorShift[];
  appointments: DeskAppointment[] | null;
  selectedDoctorId?: string;
  onSelectDoctor: (doctorId?: string) => void;
  now: number;
  loading: boolean;
  failed: boolean;
}

export function RoomDoctorSchedule({
  title, shifts, appointments, selectedDoctorId, onSelectDoctor, now, loading, failed,
}: Props) {
  return (
    <section className="reception-room-shifts" aria-labelledby="reception-room-shifts-title" aria-busy={loading}>
      <div className="reception-room-shifts-heading">
        <h2 id="reception-room-shifts-title">{title}</h2>
        {selectedDoctorId && (
          <Button type="link" onClick={() => onSelectDoctor()}>Bỏ lọc bác sĩ</Button>
        )}
      </div>
      {shifts.length > 0 && (
        <div className="reception-room-shift-list">
          {shifts.map((shift) => {
            const start = Date.parse(shift.startAt);
            const end = Date.parse(shift.endAt);
            const state = now >= end ? 'past' : now >= start ? 'current' : 'upcoming';
            const label = { past: 'Đã kết thúc', current: 'Trong ca', upcoming: 'Sắp tới' }[state];
            const count = appointments?.filter((appointment) => {
              const startAt = Date.parse(appointment.startAt);
              return appointment.doctorId === shift.doctorId && appointment.status !== 'CANCELLED'
                && startAt >= start && startAt < end;
            }).length;
            const selected = selectedDoctorId === shift.doctorId;
            return (
              <button
                key={`${shift.doctorId}:${shift.startAt}:${shift.endAt}`}
                type="button"
                className="reception-room-shift"
                data-state={state}
                aria-pressed={selected}
                onClick={() => onSelectDoctor(selected ? undefined : shift.doctorId)}
              >
                <span className="reception-room-shift-name">{shift.doctorName}</span>
                <span>{clinicTime(start)}–{clinicTime(end)}</span>
                <span className="reception-room-shift-state">{label}</span>
                <span className="reception-room-shift-count">{count == null ? '—' : `${count} lịch`}</span>
              </button>
            );
          })}
        </div>
      )}
      <div role="status">
        {loading && <p>Đang tải lịch bác sĩ…</p>}
        {failed && <p className="reception-room-shifts-warning">Chưa tải được đầy đủ lịch bác sĩ. Dùng nút Làm mới để thử lại.</p>}
        {!loading && !failed && !shifts.length && <p>Chưa có ca được phân tại phòng này.</p>}
      </div>
    </section>
  );
}
