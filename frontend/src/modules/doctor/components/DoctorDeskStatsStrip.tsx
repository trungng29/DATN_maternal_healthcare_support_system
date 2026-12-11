import {
  CheckCircleOutlined,
  ClockCircleOutlined,
  MedicineBoxOutlined,
  UsergroupAddOutlined,
} from '@ant-design/icons';
import { Tag } from 'antd';

export interface DoctorDeskStatsProps {
  currentServing: {
    ticketCode?: string;
    patientName?: string;
    status?: string;
  } | null;
  waitingCount: number;
  totalToday: number;
  completedCount: number;
}

export function DoctorDeskStatsStrip({
  currentServing,
  waitingCount,
  totalToday,
  completedCount,
}: DoctorDeskStatsProps) {
  const ticketCode = currentServing?.ticketCode;
  const counts = [
    {
      key: 'waiting',
      label: 'Chờ vào khám',
      value: waitingCount,
      unit: 'bệnh nhân',
      description: 'Đã check-in tại quầy',
      icon: ClockCircleOutlined,
    },
    {
      key: 'total',
      label: 'Tổng ca hôm nay',
      value: totalToday,
      unit: 'lượt khám',
      description: 'Lịch hẹn được phân công cho phòng',
      icon: UsergroupAddOutlined,
    },
    {
      key: 'completed',
      label: 'Đã hoàn tất',
      value: completedCount,
      unit: 'ca khám',
      description: 'Đã đóng hồ sơ khám',
      icon: CheckCircleOutlined,
    },
  ];

  return (
    <div className="doctor-desk-stats" role="group" aria-label="Thống kê hàng đợi">
      <div className="doctor-desk-metric doctor-desk-metric-serving">
        <div className="doctor-desk-metric-label">
          <MedicineBoxOutlined aria-hidden="true" />
          <span>Đang khám / Gọi số</span>
        </div>
        <div className="doctor-desk-metric-value">
          {ticketCode ? (
            <strong>STT {ticketCode}</strong>
          ) : (
            <span className="doctor-desk-metric-empty">Chưa gọi bệnh nhân</span>
          )}
          <Tag color={ticketCode ? 'green' : 'default'}>
            {ticketCode
              ? currentServing?.status === 'IN_CLINICAL_CARE' ? 'Đang khám' : 'Số đã gọi'
              : 'Trống phòng'}
          </Tag>
        </div>
        <div className="doctor-desk-metric-description">
          {currentServing?.patientName
            ? `Bệnh nhân: ${currentServing.patientName}`
            : 'Nhấn "Gọi số tiếp theo" để tiếp nhận'}
        </div>
      </div>

      {counts.map(({ key, label, value, unit, description, icon: Icon }) => (
        <div key={key} className={`doctor-desk-metric doctor-desk-metric-${key}`}>
          <div className="doctor-desk-metric-label">
            <Icon aria-hidden="true" />
            <span>{label}</span>
          </div>
          <div className="doctor-desk-metric-value">
            <strong>{value}</strong>
            <span>{unit}</span>
          </div>
          <div className="doctor-desk-metric-description">{description}</div>
        </div>
      ))}
    </div>
  );
}
