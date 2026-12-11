import { useState } from 'react';
import {
  CalendarOutlined,
  ClockCircleOutlined,
  EyeOutlined,
  MedicineBoxOutlined,
} from '@ant-design/icons';
import { Alert, Button, Empty, Space, Table, Tag, Tooltip, Typography } from 'antd';
import type { ColumnsType } from 'antd/es/table';
import type { Appointment } from '../../../services/appointment';

const { Text } = Typography;

export interface DoctorDeskRow extends Appointment {
  ticketCode?: string;
  patientName?: string;
  patientPhone?: string;
}

export interface DoctorDeskTableProps {
  rows: DoctorDeskRow[];
  loading?: boolean;
  error?: boolean;
  onRetry: () => void;
  onOpenClinical: (appointment: DoctorDeskRow) => void;
}

export function DoctorDeskTable({
  rows,
  loading,
  error,
  onRetry,
  onOpenClinical,
}: DoctorDeskTableProps) {
  const formatTime = (start?: string, end?: string) => {
    if (!start) return '—';
    try {
      const s = new Date(start).toLocaleTimeString('vi-VN', {
        hour: '2-digit',
        minute: '2-digit',
      });
      const e = end
        ? new Date(end).toLocaleTimeString('vi-VN', {
            hour: '2-digit',
            minute: '2-digit',
          })
        : '';
      return e ? `${s} - ${e}` : s;
    } catch {
      return start;
    }
  };

  const formatPatientPhone = (phone?: string) => {
    if (!phone) return 'Chưa cập nhật';
    const value = phone.trim();
    const vietnamNumber = value.match(/^\+?84([1-9]\d{8,9})$/);
    return vietnamNumber ? `0${vietnamNumber[1]}` : value;
  };

  const columns: ColumnsType<DoctorDeskRow> = [
    {
      title: 'STT',
      dataIndex: 'ticketCode',
      key: 'ticketCode',
      width: 96,
      align: 'center',
      render: (val) =>
        val ? (
          <Tag
            color="blue"
            style={{
              margin: 0,
              padding: '2px 8px',
              borderRadius: 999,
              fontSize: 11,
              fontWeight: 600,
              lineHeight: 1.35,
              fontVariantNumeric: 'tabular-nums',
              whiteSpace: 'nowrap',
              overflowWrap: 'normal',
            }}
          >
            {val}
          </Tag>
        ) : (
          <span style={{ color: '#52657d' }}>—</span>
        ),
    },
    {
      title: 'Mã lịch hẹn',
      dataIndex: 'appointmentCode',
      key: 'appointmentCode',
      width: 222,
      render: (code, record) => (
        <a
          onClick={(e) => {
            e.stopPropagation();
            onOpenClinical(record);
          }}
          style={{ fontWeight: 700, color: '#0B5CAD', cursor: 'pointer' }}
        >
          {code}
        </a>
      ),
    },
    {
      title: 'Thời gian khám',
      key: 'time',
      width: 145,
      render: (_, record) => (
        <div>
          <div style={{ fontWeight: 600, color: '#0f172a' }}>
            {formatTime(record.startAt, record.endAt)}
          </div>
          <Text type="secondary" style={{ fontSize: 11 }}>
            {record.startAt
              ? new Date(record.startAt).toLocaleDateString('vi-VN')
              : ''}
          </Text>
        </div>
      ),
    },
    {
      title: 'Bệnh nhân',
      key: 'patient',
      width: 176,
      render: (_, record) => (
        <div>
          <div style={{ fontWeight: 700, color: '#0f172a', fontSize: 14 }}>
            {record.patientName || 'Nguyễn Minh Anh'}
          </div>
          <Text type="secondary" style={{ fontSize: 12 }}>
            {formatPatientPhone(record.patientPhone)}
          </Text>
        </div>
      ),
    },
    {
      title: 'Dịch vụ y tế',
      key: 'service',
      render: (_, record) => (
        <span style={{ color: '#263951', fontSize: 13, lineHeight: 1.45 }}>
          {record.pricing?.serviceName || 'Khám thai định kỳ chuẩn y khoa'}
        </span>
      ),
    },
    {
      title: 'Trạng thái',
      dataIndex: 'status',
      key: 'status',
      width: 180,
      render: (status) => {
        if (status === 'IN_CLINICAL_CARE') {
          return <Tag color="green" style={{ fontWeight: 600 }}>Đang khám bệnh</Tag>;
        }
        if (status === 'CHECKED_IN') {
          return <Tag color="blue" style={{ fontWeight: 600 }}>Đã check-in / Chờ gọi</Tag>;
        }
        if (status === 'COMPLETED') {
          return (
            <Tag
              color="cyan"
              style={{
                display: 'inline-flex',
                alignItems: 'center',
                gap: 5,
                margin: 0,
                padding: '2px 8px',
                borderRadius: 999,
                fontSize: 11,
                fontWeight: 600,
                lineHeight: 1.35,
              }}
            >
              <span style={{ width: 5, height: 5, borderRadius: '50%', background: 'currentColor' }} />
              Đã hoàn tất
            </Tag>
          );
        }
        if (status === 'WAITING' || status === 'BOOKED' || status === 'CONFIRMED') {
          return <Tag color="gold">Chờ tiếp nhận</Tag>;
        }
        return <Tag>{status || '—'}</Tag>;
      },
    },
    {
      title: 'Thao tác',
      key: 'action',
      width: 160,
      render: (_, record) => {
        if (record.status === 'COMPLETED') return null;
        const isInCare = record.status === 'IN_CLINICAL_CARE';
        return (
          <Button
            type={isInCare ? 'primary' : 'default'}
            icon={<MedicineBoxOutlined />}
            style={
              isInCare
                ? {
                    background: '#0B5CAD',
                    borderColor: '#0B5CAD',
                    fontWeight: 600,
                  }
                : { color: '#0B5CAD', borderColor: '#bfdbfe', fontWeight: 600 }
            }
            onClick={(e) => {
              e.stopPropagation();
              onOpenClinical(record);
            }}
          >
            {isInCare ? 'Tiếp tục khám' : 'Vào khám'}
          </Button>
        );
      },
    },
  ];
  const hasActionableRows = rows.some((row) => row.status !== 'COMPLETED');
  const visibleColumns = hasActionableRows
    ? columns
    : columns.filter((column) => column.key !== 'action');

  return (
    <>
      {error && (
        <Alert
          showIcon
          type="warning"
          message="Chưa tải được lịch khám"
          description={rows.length > 0 ? 'Bảng đang hiển thị dữ liệu lần tải trước.' : undefined}
          action={<Button size="small" onClick={onRetry}>Tải lại</Button>}
          style={{ marginBottom: 12 }}
        />
      )}
      <Table<DoctorDeskRow>
        rowKey="id"
        columns={visibleColumns}
        dataSource={rows}
        loading={loading}
        onRow={(record) => ({
          onClick: () => onOpenClinical(record),
          style: { cursor: 'pointer' },
        })}
        pagination={{ pageSize: 10, showSizeChanger: false }}
        locale={{
          emptyText: loading || error ? null : (
            <Empty
              image={Empty.PRESENTED_IMAGE_SIMPLE}
              description="Không có bệnh nhân nào trong hàng đợi của bộ lọc hiện tại"
            />
          ),
        }}
      />
    </>
  );
}
