import { Table, Tag, Typography } from 'antd';
import type { ColumnsType } from 'antd/es/table';
import dayjs from 'dayjs';
import type { ReactNode } from 'react';
import {
  amountTotalOf,
  paymentStatusOf,
  type DeskAppointment,
  type PatientMap,
} from '../../../services/receptionDesk';
import {
  clinicDate,
  clinicTime,
  money,
  payMeta,
  sourceMeta,
  statusMeta,
} from '../utils/appointmentMeta';

interface Props {
  data: DeskAppointment[];
  patients: PatientMap;
  loading?: boolean;
  descend?: boolean;
  hidePatientCols?: boolean;
  compact?: boolean;
  hideRoom?: boolean;
  emptyText?: ReactNode;
  onOpen: (a: DeskAppointment) => void;
  onOpenPatient?: (a: DeskAppointment) => void;
  onCheckIn?: (a: DeskAppointment) => void;
}

export function AppointmentTable({
  data,
  patients,
  loading,
  descend,
  hidePatientCols,
  compact,
  hideRoom,
  emptyText = 'Không có lịch nào',
  onOpen,
  onOpenPatient,
  onCheckIn: _onCheckIn,
}: Props) {
  const today = clinicDate.format(Date.now());

  const renderTimeAndDate = (_: unknown, a: DeskAppointment) => (
    <div className="reception-table-cell reception-table-numeric">
      <span className="reception-table-primary">
        {clinicTime(a.startAt)} – {clinicTime(a.endAt)}
      </span>
      <span className="reception-table-secondary">
        {a.date ? dayjs(a.date).format('DD/MM/YYYY') : '—'}
      </span>
    </div>
  );

  // 1. Chế độ COMPACT (bảng lịch hẹn trong thẻ bệnh nhân)
  const compactColumns: ColumnsType<DeskAppointment> = [
    {
      title: 'STT',
      dataIndex: 'queueCode',
      width: 92,
      align: 'center',
      render: (v?: string) =>
        v ? (
          <Tag
            color="blue"
            style={{ fontWeight: 700, fontSize: 12, margin: 0, whiteSpace: 'nowrap' }}
          >
            {v}
          </Tag>
        ) : (
          '—'
        ),
    },
    {
      title: 'Mã lịch',
      dataIndex: 'code',
      width: 125,
      render: (v: string) => (
        <Typography.Text strong style={{ color: '#0B5CAD', fontSize: 13 }}>
          {v}
        </Typography.Text>
      ),
    },
    {
      title: 'Thời gian khám',
      width: 135,
      defaultSortOrder: descend ? 'descend' : 'ascend',
      sorter: (a, b) => dayjs(a.startAt).valueOf() - dayjs(b.startAt).valueOf(),
      render: renderTimeAndDate,
    },
    {
      title: 'Dịch vụ y tế',
      dataIndex: 'service',
      width: 220,
      render: (v: string) => (
        <div
          style={{
            lineHeight: 1.45,
            color: '#1f2937',
            fontWeight: 500,
            whiteSpace: 'normal',
            wordBreak: 'break-word',
          }}
        >
          {v || '—'}
        </div>
      ),
    },
    {
      title: 'Phòng',
      dataIndex: 'roomCode',
      width: 75,
      align: 'center',
      render: (v: string) =>
        v ? (
          <Tag color="blue" style={{ margin: 0 }}>
            {v}
          </Tag>
        ) : (
          '—'
        ),
    },
    {
      title: 'Bác sĩ & Chuyên khoa',
      width: 165,
      render: (_, a) => (
        <div style={{ display: 'flex', flexDirection: 'column', gap: 2 }}>
          <span style={{ fontWeight: 600, color: '#111827' }}>
            {a.doctorName || '—'}
          </span>
          {a.specialty && a.specialty !== '—' && (
            <span style={{ fontSize: 12, color: '#6b7280' }}>
              {a.specialty}
            </span>
          )}
        </div>
      ),
    },
    {
      title: 'Trạng thái',
      dataIndex: 'status',
      width: 130,
      render: (v: DeskAppointment['status']) => (
        <Tag
          color={statusMeta[v]?.color}
          style={{
            fontSize: 11,
            margin: 0,
            padding: '0 6px',
            lineHeight: '20px',
            borderRadius: 4,
          }}
        >
          {statusMeta[v]?.label ?? v}
        </Tag>
      ),
    },
    {
      title: 'Thanh toán',
      width: 110,
      render: (_, a) => {
        const s = paymentStatusOf(a);
        return (
          <Tag
            color={payMeta[s].color}
            style={{
              fontSize: 11,
              margin: 0,
              padding: '0 6px',
              lineHeight: '20px',
              borderRadius: 4,
            }}
          >
            {payMeta[s].label}
          </Tag>
        );
      },
    },
  ];

  const fullColumns: ColumnsType<DeskAppointment> = [
    {
      title: 'STT',
      dataIndex: 'queueCode',
      width: 96,
      align: 'center',
      render: (v?: string) =>
        v ? (
          <Tag
            color="blue"
            className="reception-table-badge reception-table-numeric"
            style={{ whiteSpace: 'nowrap', overflowWrap: 'normal' }}
          >
            {v}
          </Tag>
        ) : (
          <span className="reception-table-secondary">—</span>
        ),
    },
    {
      title: 'Mã lịch',
      dataIndex: 'code',
      width: 222,
      render: (v: string, a: DeskAppointment) => (
        <div className="reception-table-cell">
          <span className="reception-table-primary reception-table-code">{v}</span>
          <Tag
            color={sourceMeta[a.source]?.color}
            className="reception-table-badge"
          >
            {a.source === 'WALK_IN' ? 'Vãng lai' : 'Đặt trước'}
          </Tag>
        </div>
      ),
    },
    {
      title: 'Thời gian khám',
      width: 145,
      defaultSortOrder: descend ? 'descend' : 'ascend',
      sorter: (a, b) => dayjs(a.startAt).valueOf() - dayjs(b.startAt).valueOf(),
      render: renderTimeAndDate,
    },
    ...(!hidePatientCols
      ? [
          {
            title: 'Bệnh nhân',
            width: 176,
            render: (_: unknown, a: DeskAppointment) => {
              const p = patients[a.patientId];
              const name = p?.fullName ?? a.patientId;
              return (
                <div className="reception-table-cell">
                  {onOpenPatient ? (
                    <button
                      type="button"
                      className="reception-table-primary reception-table-patient-link"
                      onClick={(event) => {
                        event.stopPropagation();
                        onOpenPatient(a);
                      }}
                    >
                      {name}
                    </button>
                  ) : (
                    <span className="reception-table-primary">{name}</span>
                  )}
                  {p?.phone && (
                    <span className="reception-table-secondary reception-table-numeric">
                      {p.phone}
                    </span>
                  )}
                </div>
              );
            },
          },
        ]
      : []),
    {
      title: 'Dịch vụ y tế',
      dataIndex: 'service',
      render: (v: string) => (
        <span className="reception-table-service">{v || '—'}</span>
      ),
    },
    {
      title: hideRoom ? 'Bác sĩ' : 'Phòng & Bác sĩ',
      width: hideRoom ? 197 : 218,
      render: (_, a) => (
        <div className="reception-table-cell">
          <span className="reception-table-primary">{a.doctorName || '—'}</span>
          <div className="reception-table-doctor-meta">
            {!hideRoom && a.roomCode && (
              <Tag color="blue" className="reception-table-badge reception-table-numeric">
                {a.roomCode}
              </Tag>
            )}
            {a.specialty && a.specialty !== '—' && (
              <span className="reception-table-secondary">{a.specialty}</span>
            )}
          </div>
        </div>
      ),
    },
    {
      title: 'Trạng thái',
      dataIndex: 'status',
      width: 156,
      render: (v: DeskAppointment['status']) => (
        <Tag
          color={statusMeta[v]?.color}
          className="reception-table-badge reception-table-state"
        >
          <span>{statusMeta[v]?.label ?? v}</span>
        </Tag>
      ),
    },
    {
      title: 'Thanh toán',
      width: 150,
      render: (_, a) => {
        const s = paymentStatusOf(a);
        return (
          <div className="reception-table-cell">
            <span className="reception-table-primary reception-table-numeric">
              {money(amountTotalOf(a))}
            </span>
            <Tag
              color={payMeta[s].color}
              className="reception-table-badge"
            >
              {payMeta[s].label}
            </Tag>
          </div>
        );
      },
    },
  ];

  return (
    <Table<DeskAppointment>
      size="large"
      rowKey="id"
      loading={loading}
      columns={compact ? compactColumns : fullColumns}
      dataSource={data}
      sticky
      tableLayout="fixed"
      scroll={{ x: compact ? 900 : 1320 }}
      pagination={{
        pageSize: 10,
        showSizeChanger: true,
        showTotal: (t) => `${t} lịch`,
      }}
      onRow={(a) => ({
        onClick: () => onOpen(a),
        tabIndex: 0,
        onKeyDown: (event) => {
          if (event.target !== event.currentTarget || !['Enter', ' '].includes(event.key)) return;
          event.preventDefault();
          onOpen(a);
        },
        style: {
          cursor: 'pointer',
          background: a.date === today && descend ? '#F3F9FF' : undefined,
        },
      })}
      locale={{ emptyText }}
    />
  );
}
