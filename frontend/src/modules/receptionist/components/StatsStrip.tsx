import type { AppointmentStatus, DeskAppointment } from '../../../services/receptionDesk';
import { statusMeta } from '../utils/appointmentMeta';

const primaryStatuses: AppointmentStatus[] = ['BOOKED', 'CHECKED_IN', 'IN_CLINICAL_CARE', 'COMPLETED'];
const otherStatuses: AppointmentStatus[] = ['CANCELLED', 'NO_SHOW', 'REASSIGNMENT_REQUIRED'];

interface Props {
  data: DeskAppointment[];
  status?: AppointmentStatus;
  onSelect: (status?: AppointmentStatus) => void;
}

export function StatsStrip({ data, status, onSelect }: Props) {
  const counts = new Map<AppointmentStatus, number>();
  for (const appointment of data) {
    counts.set(appointment.status, (counts.get(appointment.status) ?? 0) + 1);
  }
  const visibleStatuses = [...primaryStatuses, ...otherStatuses.filter((value) => counts.has(value) || value === status)];
  return (
    <div className="reception-schedule-stats" role="group" aria-label="Lọc lịch hẹn theo trạng thái">
      <button type="button" aria-pressed={!status} onClick={() => onSelect()}>
        <span>Tổng ca hẹn</span>
        <strong>{data.length}</strong>
      </button>
      {visibleStatuses.map((value) => (
        <button type="button" key={value} aria-pressed={status === value} onClick={() => onSelect(status === value ? undefined : value)}>
          <span>{statusMeta[value].label}</span>
          <strong>{counts.get(value) ?? 0}</strong>
        </button>
      ))}
    </div>
  );
}
