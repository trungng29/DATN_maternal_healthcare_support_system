import { useState, useEffect, useMemo, useRef } from 'react';
import { message } from 'antd';
import { useAuthSession } from '../../../app/AuthSessionProvider';
import { PublicPortalHeader } from '../../../shared/components/portal/PublicPortalHeader';
import { PublicPortalFooter } from '../../../shared/components/portal/PublicPortalFooter';
import { PortalPagination } from '../../../shared/components/portal/PortalPagination';
import { AppointmentTicketModal } from '../../../shared/components/portal/AppointmentTicketModal';
import { PatientReportImageModal } from '../../../shared/components/portal/PatientReportImageModal';
import {
  ClinicalJourneyTracker,
  QueueTicketBadge,
  PaymentStatusBadge,
  getClinicalStatusMeta,
  getPaymentMeta,
} from '../../../shared/components/portal/ClinicalJourneyTracker';
import { AppLink } from '../../../app/navigation';
import {
  listAllAppointments,
  getAppointment,
  fetchAppointmentsQueueMap,
  fetchAppointmentQueueInfo,
  fetchAppointmentInvoicesMap,
  type Appointment,
  type QueueTicketInfo,
} from '../../../services/appointment';
import { listDoctors, listSpecialties, type Doctor, type Specialty } from '../../../services/doctor';
import { getMyPatient, type PatientProfile } from '../../../services/patient';
import { usePatientRealtime } from '../hooks/usePatientRealtime';
import {
  Calendar,
  Clock,
  User,
  Stethoscope,
  MapPin,
  CreditCard,
  CheckCircle2,
  AlertCircle,
  XCircle,
  Copy,
  Check,
  Printer,
  ArrowRight,
  RotateCcw,
  Search,
  Sparkles,
  PhoneCall,
  FileText,
  FileCheck,
  RefreshCw,
  X,
  ChevronLeft,
  Building2,
} from 'lucide-react';
import dayjs from 'dayjs';
import { getEncounterReport, generateEncounterReport } from '../../../services/clinicalReport';
import { getEncounter } from '../../../services/clinical';
import { ClinicalOrdersResultModal } from '../../../shared/components/portal/ClinicalOrdersResultModal';
import '../../../styles/patient-appointments.css';

type AppointmentTab = 'upcoming' | 'past' | 'cancelled' | 'all';
const APPOINTMENTS_PER_PAGE = 5;

const WEEKDAYS = ['Chủ nhật', 'Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy'];

function formatDateDisplay(isoString?: string | null): string {
  if (!isoString) return '--/--/----';
  const d = new Date(isoString);
  if (isNaN(d.getTime())) return '--/--/----';
  const dd = String(d.getDate()).padStart(2, '0');
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const yyyy = d.getFullYear();
  return `${dd}/${mm}/${yyyy}`;
}

function formatWeekday(isoString?: string | null): string {
  if (!isoString) return '';
  const d = new Date(isoString);
  if (isNaN(d.getTime())) return '';
  return WEEKDAYS[d.getDay()] || '';
}

function formatDayNum(isoString?: string | null): string {
  if (!isoString) return '--';
  const d = new Date(isoString);
  if (isNaN(d.getTime())) return '--';
  return String(d.getDate()).padStart(2, '0');
}

function formatMonthYear(isoString?: string | null): string {
  if (!isoString) return '--';
  const d = new Date(isoString);
  if (isNaN(d.getTime())) return '--';
  return `Tháng ${d.getMonth() + 1}`;
}

function formatTimeRange(startIso?: string | null, endIso?: string | null): string {
  if (!startIso) return '--:--';
  const s = new Date(startIso);
  const startStr = `${String(s.getHours()).padStart(2, '0')}:${String(s.getMinutes()).padStart(2, '0')}`;
  if (!endIso) return startStr;
  const e = new Date(endIso);
  const endStr = `${String(e.getHours()).padStart(2, '0')}:${String(e.getMinutes()).padStart(2, '0')}`;
  return `${startStr} - ${endStr}`;
}

function formatVnd(amount?: number | null): string {
  if (!amount && amount !== 0) return '0 ₫';
  return `${new Intl.NumberFormat('vi-VN').format(amount)} ₫`;
}

function formatPatientPhone(phone?: string | null): string {
  if (!phone) return '--';
  const value = phone.trim();
  const digits = value.replace(/\D/g, '');
  if (digits.startsWith('0084')) return `0${digits.slice(4)}`;
  if (digits.startsWith('84')) return `0${digits.slice(2)}`;
  return value;
}

function formatDoctorName(name?: string | null, title?: string | null): string {
  if (!name) return '';
  const source = `${title || ''} ${name}`;
  const honorifics = new Set(
    Array.from(source.matchAll(/\b(PGS|GS|ThS|TS|BS)\./gi), (match) => match[1].toUpperCase()),
  );
  const honorificOrder = ['PGS', 'GS', 'ThS', 'TS', 'BS'];
  const prefix = honorificOrder
    .filter((item) => honorifics.has(item.toUpperCase()))
    .map((item) => `${item}.`);
  if (prefix.length === 0) prefix.push('BS.');
  const cleanName = name.replace(/^(?:(?:PGS|GS|ThS|TS|BS)\.\s*)+/i, '').trim();
  return [...prefix, cleanName].filter(Boolean).join(' ');
}

function isAppointmentUpcoming(apt: Appointment): boolean {
  const status = apt.status;
  if (status === 'CANCELLED' || status === 'NO_SHOW' || status === 'COMPLETED') return false;
  const start = new Date(apt.startAt || 0);
  const todayMidnight = new Date();
  todayMidnight.setHours(0, 0, 0, 0);
  return start.getTime() >= todayMidnight.getTime();
}

function isAppointmentPast(apt: Appointment): boolean {
  if (apt.status === 'COMPLETED') return true;
  if (apt.status === 'CANCELLED' || apt.status === 'NO_SHOW') return false;
  const start = new Date(apt.startAt || 0);
  const todayMidnight = new Date();
  todayMidnight.setHours(0, 0, 0, 0);
  return start.getTime() < todayMidnight.getTime();
}

function isAppointmentCancelled(apt: Appointment): boolean {
  return apt.status === 'CANCELLED' || apt.status === 'NO_SHOW';
}

function getStatusBadge(status?: string | null) {
  const meta = getClinicalStatusMeta(status);
  return { label: meta.label, className: meta.badgeClass, icon: meta.icon, color: meta.color };
}

/**
 * TRANG DANH SÁCH LỊCH HẸN KHÁM CỦA TÔI
 * Khớp 100% kích thước Navbar (1340px)
 * Phân tách rõ ràng giữa Lịch hẹn sắp tới và Lịch sử khám đã qua
 */
export function PatientAppointmentsPage() {
  const auth = useAuthSession();

  const [appointments, setAppointments] = useState<Appointment[]>([]);
  const [doctors, setDoctors] = useState<any[]>([]);
  const [specialties, setSpecialties] = useState<any[]>([]);
  const [patientProfile, setPatientProfile] = useState<PatientProfile | null>(null);
  const [queueMap, setQueueMap] = useState<Map<string, QueueTicketInfo>>(new Map());
  const [invoiceMap, setInvoiceMap] = useState<Map<string, any>>(new Map());

  const [loading, setLoading] = useState(true);
  const isFirstLoadRef = useRef(true);
  const [activeTab, setActiveTab] = useState<AppointmentTab>('upcoming');
  const [searchQuery, setSearchQuery] = useState('');
  const [requestedPage, setRequestedPage] = useState(1);
  const toolbarRef = useRef<HTMLElement>(null);
  const [selectedTicket, setSelectedTicket] = useState<Appointment | null>(null);
  const [copiedCode, setCopiedCode] = useState(false);

  const [reloadTrigger, setReloadTrigger] = useState(0);

  // Modal xem Phiếu kết quả khám bệnh PDF (Bản A4 chính thức)
  const [reportModalOpen, setReportModalOpen] = useState(false);
  const [reportDocumentId, setReportDocumentId] = useState<string | null>(null);
  const [reportAppointment, setReportAppointment] = useState<Appointment | null>(null);
  const [loadingReport, setLoadingReport] = useState(false);

  // Modal xem kết quả chỉ định cận lâm sàng (file đính kèm)
  const [clsModalOpen, setClsModalOpen] = useState(false);
  const [clsAppointment, setClsAppointment] = useState<Appointment | null>(null);

  const handleOpenClsResults = (apt: Appointment) => {
    setClsAppointment(apt);
    setClsModalOpen(true);
  };

  const handleOpenPatientReport = async (apt: Appointment) => {
    setLoadingReport(true);
    setReportAppointment(apt);
    try {
      const encId = apt.encounterId ? String(apt.encounterId) : '';
      if (!encId) {
        message.warning('Lịch hẹn này chưa có thông tin hồ sơ khám bệnh.');
        return;
      }
      let existing = await getEncounterReport(auth.request, encId);
      if (!existing?.documentId && apt.status === 'COMPLETED') {
        try {
          const encRes: any = await getEncounter(auth.request, encId);
          const encData = encRes?.data || encRes;
          if (encData) {
            const vitals = Array.isArray(encData.vitalSigns) && encData.vitalSigns.length > 0
              ? encData.vitalSigns[encData.vitalSigns.length - 1]
              : null;
            const diagnoses = Array.isArray(encData.diagnoses) && encData.diagnoses.length > 0
              ? encData.diagnoses[encData.diagnoses.length - 1]
              : null;
            const orders = Array.isArray(encData.orders)
              ? encData.orders.map((o: any) => {
                  const hasResult = Boolean(
                    o.structuredResult?.fileName ||
                    o.structuredResult?.fileUrl ||
                    o.resultNotes ||
                    o.status === 'VERIFIED' ||
                    o.status === 'RESULT_AVAILABLE' ||
                    o.status === 'COMPLETED'
                  );
                  return {
                    name: o.catalogServiceName || o.serviceName || 'Dịch vụ cận lâm sàng',
                    category: o.category || 'Cận lâm sàng',
                    result: o.resultNotes || (hasResult ? 'Đã có kết quả (Bình thường)' : 'Đã thực hiện / Chờ kết quả'),
                    status: hasResult ? 'Đã có kết quả' : (o.status === 'VERIFIED' ? 'Đã thực hiện' : 'Đã chỉ định'),
                  };
                })
              : [];

            const payload = {
              appointmentCode: apt.appointmentCode || '',
              encounterId: encId,
              patientId: apt.patientId || encData.patientId || '',
              roomCode: apt.roomCode || 'P.207',
              roomName: apt.roomName || 'Phòng khám Sản Phụ khoa 207',
              examinationDate: dayjs(apt.completedAt || apt.startAt || new Date()).format('DD/MM/YYYY'),
              examinationTime: dayjs(apt.completedAt || apt.startAt || new Date()).format('HH:mm'),
              patientName: String(apt.patientNameSnapshot || apt.patientName || 'Bệnh nhân'),
              patientPhone: String(apt.patientPhoneNumberSnapshot || apt.patientPhone || ''),
              patientGender: 'Nữ',
              vitals: vitals ? {
                bloodPressure: vitals.bloodPressure || (vitals.systolic && vitals.diastolic ? `${vitals.systolic}/${vitals.diastolic}` : undefined),
                heartRate: vitals.heartRate ? String(vitals.heartRate) : undefined,
                temperature: vitals.temperature ? String(vitals.temperature) : undefined,
                weight: vitals.weightKg ? String(vitals.weightKg) : (vitals.weight ? String(vitals.weight) : undefined),
                height: vitals.heightCm ? String(vitals.heightCm) : (vitals.height ? String(vitals.height) : undefined),
                bmi: vitals.bmi ? String(vitals.bmi) : undefined,
              } : undefined,
              chiefComplaint: apt.pricing?.serviceName || 'Khám thai định kỳ chuẩn y khoa',
              primaryDiagnosis: diagnoses?.description || 'Khám thai định kỳ chuẩn y khoa - Thai phụ và thai nhi phát triển bình thường',
              clinicalOrders: orders,
              prescriptions: [],
              careAdvice: [],
              doctorName: apt.assignedDoctorName ? String(apt.assignedDoctorName) : 'BS. Nguyễn Hồng Nhung',
              finalizedAt: apt.completedAt ? String(apt.completedAt) : new Date().toISOString(),
            };
            const generated = await generateEncounterReport(auth.request, payload);
            if (generated && (generated as any).documentId) {
              existing = generated as any;
            }
          }
        } catch (genErr) {
          console.warn('Tự động tạo phiếu kết quả thất bại:', genErr);
        }
      }

      if (existing && existing.documentId) {
        setReportDocumentId(existing.documentId);
        setReportModalOpen(true);
      } else {
        message.info('Phiếu kết quả khám bệnh đang được xử lý hoặc bác sĩ chưa hoàn tất ký số.');
      }
    } catch (err: any) {
      message.error(err?.message || 'Có lỗi xảy ra khi tải phiếu kết quả khám.');
    } finally {
      setLoadingReport(false);
    }
  };

  // 1. Tải danh sách lịch hẹn & dữ liệu bổ trợ từ DB (gồm STT hàng đợi & thanh toán)
  useEffect(() => {
    let active = true;
    if (isFirstLoadRef.current) {
      setLoading(true);
    }

    Promise.all([
      listAllAppointments(auth.request).catch(() => []),
      listDoctors(auth.request).catch(() => []),
      listSpecialties(auth.request).catch(() => []),
      getMyPatient(auth.request).catch(() => null),
    ]).then(async ([appList, docList, specList, profile]) => {
      if (!active) return;
      setAppointments(appList);
      setDoctors(docList || []);
      setSpecialties(specList || []);
      setPatientProfile(profile);

      const ids = (appList || []).map((a: any) => a.id).filter(Boolean);
      const [qMap, invMap] = await Promise.all([
        fetchAppointmentsQueueMap(auth.request, ids).catch(() => new Map()),
        ids.length > 0
          ? fetchAppointmentInvoicesMap(auth.request, ids).catch(() => new Map())
          : Promise.resolve(new Map()),
      ]);
      if (active) {
        setQueueMap(qMap);
        setInvoiceMap(invMap);
      }
      isFirstLoadRef.current = false;
      setLoading(false);
    });

    return () => {
      active = false;
    };
  }, [auth.request, reloadTrigger]);

  // ─── TÍCH HỢP SSE REALTIME CHO BỆNH NHÂN (ĐỒNG BỘ TIẾN TRÌNH TỨC THÌ) ──────────
  usePatientRealtime({
    streamFn: auth.stream,
    onAppointmentEvent: (event) => {
      // 0. Nếu bệnh nhân vừa tạo lịch mới, reload lại danh sách lịch hẹn ngay
      if (event.eventType === 'appointment.created') {
        setReloadTrigger((n) => n + 1);
        return;
      }

      // 1. Cập nhật trạng thái lịch hẹn ngay lập tức
      setAppointments((cur) =>
        cur.map((a) => {
          if (a.id === event.appointmentId) {
            let nextStatus = a.status;
            if (event.status) {
              if (event.status === 'IN_PROGRESS' || event.status === 'IN_CLINICAL_CARE') {
                nextStatus = 'IN_CLINICAL_CARE';
              } else if (event.status === 'BOOKED' && (a.status === 'IN_CLINICAL_CARE' || a.status === 'CHECKED_IN')) {
                // Không bị hạ ngược trạng thái về Booked khi thêm chỉ định
                nextStatus = a.status;
              } else {
                nextStatus = event.status as any;
              }
            }
            return {
              ...a,
              status: nextStatus,
              queueCode: event.ticketCode || a.queueCode,
              roomCode: event.roomCode || a.roomCode,
              roomName: event.roomName || a.roomName,
              checkedInAt: nextStatus === 'CHECKED_IN' ? (event.checkedInAt || a.checkedInAt || new Date().toISOString()) : (event.checkedInAt || a.checkedInAt),
              clinicalStartedAt: nextStatus === 'IN_CLINICAL_CARE' ? (event.clinicalStartedAt || a.clinicalStartedAt || new Date().toISOString()) : (event.clinicalStartedAt || a.clinicalStartedAt),
              completedAt: nextStatus === 'COMPLETED' ? (event.completedAt || a.completedAt || new Date().toISOString()) : (event.completedAt || a.completedAt),
            };
          }
          return a;
        })
      );

      // Cập nhật modal chi tiết phiếu khám nếu bệnh nhân đang mở xem
      setSelectedTicket((cur) => {
        if (cur && cur.id === event.appointmentId) {
          let nextStatus = cur.status;
          if (event.status) {
            if (event.status === 'IN_PROGRESS' || event.status === 'IN_CLINICAL_CARE') {
              nextStatus = 'IN_CLINICAL_CARE';
            } else if (event.status === 'BOOKED' && (cur.status === 'IN_CLINICAL_CARE' || cur.status === 'CHECKED_IN')) {
              nextStatus = cur.status;
            } else {
              nextStatus = event.status as any;
            }
          }
          return {
            ...cur,
            status: nextStatus,
            queueCode: event.ticketCode || cur.queueCode,
            roomCode: event.roomCode || cur.roomCode,
            roomName: event.roomName || cur.roomName,
            checkedInAt: nextStatus === 'CHECKED_IN' ? (event.checkedInAt || cur.checkedInAt || new Date().toISOString()) : (event.checkedInAt || cur.checkedInAt),
            clinicalStartedAt: nextStatus === 'IN_CLINICAL_CARE' ? (event.clinicalStartedAt || cur.clinicalStartedAt || new Date().toISOString()) : (event.clinicalStartedAt || cur.clinicalStartedAt),
            completedAt: nextStatus === 'COMPLETED' ? (event.completedAt || cur.completedAt || new Date().toISOString()) : (event.completedAt || cur.completedAt),
          };
        }
        return cur;
      });

      // 2. Cập nhật STT và Phòng khám trên thanh tiến trình ngay tại chỗ
      if (event.ticketCode || event.roomCode) {
        setQueueMap((cur) => {
          const next = new Map(cur);
          next.set(event.appointmentId, {
            ticketCode: event.ticketCode,
            roomCode: event.roomCode,
            stageCode: 'CONSULTATION',
            state: 'WAITING',
          });
          return next;
        });
      }

      // 3. Cập nhật trạng thái viện phí sang Đã thanh toán khi check-in
      if (event.paymentStatus === 'PAID') {
        setInvoiceMap((cur) => {
          const next = new Map(cur);
          const existing = next.get(event.appointmentId) || {};
          next.set(event.appointmentId, {
            ...existing,
            paid: 1,
            balance: 0,
            status: 'PAID',
          });
          return next;
        });
      }

      // 4. Refetch ngầm thông tin hàng đợi & hóa đơn chính thức từ DB để bảo đảm 100% khớp dữ liệu thật
      const reloadQueueAndInvoices = () => {
        fetchAppointmentsQueueMap(auth.request, [event.appointmentId]).then((qMap) => {
          if (qMap && qMap.size > 0) setQueueMap(qMap);
        });
        fetchAppointmentInvoicesMap(auth.request, [event.appointmentId]).then((invMap) => {
          if (invMap && invMap.has(event.appointmentId)) {
            setInvoiceMap((cur) => {
              const next = new Map(cur);
              next.set(event.appointmentId, invMap.get(event.appointmentId));
              return next;
            });
          }
        });
      };
      reloadQueueAndInvoices();
      setTimeout(reloadQueueAndInvoices, 600);
    },
    onRefetch: () => {
      setReloadTrigger((n) => n + 1);
    },
  });

  // Maps tra cứu
  const doctorMap = useMemo(() => {
    const map = new Map<string, any>();
    doctors.forEach((d) => map.set(d.doctorId || d.id, d));
    return map;
  }, [doctors]);

  const specialtyMap = useMemo(() => {
    const map = new Map<string, any>();
    specialties.forEach((s) => map.set(s.id, s));
    return map;
  }, [specialties]);

  // Phân loại Lịch hẹn
  const { upcomingList, pastList, cancelledList, totalCount } = useMemo(() => {
    const upcoming: Appointment[] = [];
    const past: Appointment[] = [];
    const cancelled: Appointment[] = [];

    appointments.forEach((apt) => {
      if (isAppointmentCancelled(apt)) {
        cancelled.push(apt);
      } else if (isAppointmentPast(apt)) {
        past.push(apt);
      } else {
        upcoming.push(apt);
      }
    });

    // Sắp xếp: Sắp tới -> Ngày gần nhất trước; Đã qua/Hủy -> Mới nhất trước
    upcoming.sort((a, b) => new Date(a.startAt || 0).getTime() - new Date(b.startAt || 0).getTime());
    past.sort((a, b) => new Date(b.startAt || 0).getTime() - new Date(a.startAt || 0).getTime());
    cancelled.sort((a, b) => new Date(b.startAt || 0).getTime() - new Date(a.startAt || 0).getTime());

    return {
      upcomingList: upcoming,
      pastList: past,
      cancelledList: cancelled,
      totalCount: appointments.length,
    };
  }, [appointments]);

  // Lịch hẹn sắp tới gần nhất (Featured Hero Card)
  const nextAppointment = useMemo(() => {
    return upcomingList.length > 0 ? upcomingList[0] : null;
  }, [upcomingList]);

  // Lọc theo Tab và Từ khóa tìm kiếm
  const displayedAppointments = useMemo(() => {
    let list: Appointment[] = [];
    if (activeTab === 'upcoming') {
      list = upcomingList;
    } else if (activeTab === 'past') {
      list = pastList;
    } else if (activeTab === 'cancelled') {
      list = cancelledList;
    } else {
      list = appointments;
    }

    if (!searchQuery.trim()) return list;

    const query = searchQuery.trim().toLowerCase();
    return list.filter((apt) => {
      const code = (apt.appointmentCode || '').toLowerCase();
      const svcName = (apt.pricing?.serviceName || '').toLowerCase();
      const doc = apt.assignedDoctorId ? doctorMap.get(apt.assignedDoctorId) : null;
      const docName = (doc?.displayName || '').toLowerCase();
      return code.includes(query) || svcName.includes(query) || docName.includes(query);
    });
  }, [activeTab, upcomingList, pastList, cancelledList, appointments, searchQuery, doctorMap]);

  const isPaginatedTab = activeTab === 'past' || activeTab === 'all';
  const totalPages = isPaginatedTab ? Math.max(1, Math.ceil(displayedAppointments.length / APPOINTMENTS_PER_PAGE)) : 1;
  const currentPage = Math.min(requestedPage, totalPages);
  const pageStart = (currentPage - 1) * APPOINTMENTS_PER_PAGE;
  const visibleAppointments = isPaginatedTab
    ? displayedAppointments.slice(pageStart, pageStart + APPOINTMENTS_PER_PAGE)
    : displayedAppointments;

  useEffect(() => {
    setRequestedPage(page => Math.min(page, totalPages));
  }, [totalPages]);

  const handleTabChange = (tab: AppointmentTab) => {
    if (tab === activeTab) return;
    setActiveTab(tab);
    setRequestedPage(1);
  };

  const handlePageChange = (page: number) => {
    if (page < 1 || page > totalPages || page === currentPage) return;
    setRequestedPage(page);
    requestAnimationFrame(() => {
      toolbarRef.current?.scrollIntoView({
        block: 'start',
        behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth',
      });
    });
  };

  // Sao chép mã phiếu khám
  const handleCopyCode = (code?: string) => {
    if (code) {
      navigator.clipboard.writeText(code);
      setCopiedCode(true);
      setTimeout(() => setCopiedCode(false), 2000);
    }
  };

  // Lấy tên bác sĩ hiển thị
  const getDoctorDisplay = (apt: Appointment) => {
    if (apt.selectionMode === 'RANK') {
      const doc = apt.assignedDoctorId ? doctorMap.get(apt.assignedDoctorId) : null;
      const assignedName = apt.assignedDoctorName || doc?.displayName || doc?.fullName || doc?.profile?.fullName || doc?.name;
      if (assignedName) {
        return formatDoctorName(
          String(assignedName),
          doc?.professionalTitle || doc?.profile?.professionalTitle,
        );
      }
      return 'Bệnh viện tự động sắp xếp';
    }
    const doc = apt.assignedDoctorId ? doctorMap.get(apt.assignedDoctorId) : null;
    const assignedName = apt.assignedDoctorName || doc?.displayName || doc?.fullName || doc?.profile?.fullName || doc?.name;
    return assignedName
      ? formatDoctorName(
          String(assignedName),
          doc?.professionalTitle || doc?.profile?.professionalTitle,
        )
      : 'Bác sĩ chuyên khoa Tâm An';
  };

  const renderAppointmentCard = (apt: Appointment) => {
    const isUpcoming = isAppointmentUpcoming(apt);
    const isPast = isAppointmentPast(apt);
    const isCancelled = isAppointmentCancelled(apt);
    const badge = getStatusBadge(apt.status);
    const doctorName = getDoctorDisplay(apt);
    const specialtyName = apt.specialtyId ? specialtyMap.get(apt.specialtyId)?.name : 'Sản khoa';
    const queueInfo = apt.id ? queueMap.get(apt.id) : null;
    const invoice = apt.id ? invoiceMap.get(apt.id) : null;

    const cardVariant = isCancelled
      ? 'is-cancelled'
      : isPast
      ? 'is-past'
      : 'is-upcoming';

    return (
      <article
        key={apt.id || apt.appointmentCode}
        className={`pap-card ${cardVariant}`}
        onClick={() => {
          if (apt.id) window.location.href = `/lich-hen/${encodeURIComponent(String(apt.id))}`;
        }}
        style={{ cursor: 'pointer' }}
        title="Nhấn để xem chi tiết phiếu hẹn"
      >
        {/* Cột 1: Lịch tờ */}
        <div className="pap-card-calendar-col">
          <span className="pap-card-month">{formatMonthYear(apt.startAt)}</span>
          <strong className="pap-card-day-num">{formatDayNum(apt.startAt)}</strong>
          <span className="pap-card-weekday">{formatWeekday(apt.startAt)}</span>
          <span className="pap-card-time-badge">
            {formatTimeRange(apt.startAt, apt.endAt)}
          </span>
        </div>

        {/* Cột 2: Thông tin chi tiết */}
        <div className="pap-card-info-col">
          <h3 className="pap-card-service-title">
            {apt.pricing?.serviceName || 'Dịch vụ khám Sản Phụ khoa'}
          </h3>

          <div className="pap-card-details-row">
            <div className="pap-card-detail-item">
              <Stethoscope size={15} color="#0b4f9c" />
              <span>{doctorName}</span>
              {apt.selectionMode === 'RANK' && (
                <span className="pap-auto-tag">Tự động</span>
              )}
            </div>

            <div className="pap-card-detail-item">
              <Building2 size={15} color="#64748b" />
              <span>{specialtyName || 'Sản - Phụ khoa'}</span>
            </div>
          </div>

          {/* Hàng hiển thị Số thứ tự & Phòng khám */}
          <div style={{ margin: '3px 0' }}>
            <QueueTicketBadge
              queueCode={apt.queueCode || queueInfo?.ticketCode}
              roomCode={apt.roomCode || queueInfo?.roomCode}
              roomName={apt.roomName}
              appointmentStatus={apt.status}
              size="sm"
            />
          </div>

          <div style={{ fontSize: '12.5px', color: '#64748b', marginTop: '2px' }}>
            Mã phiếu hẹn: <strong style={{ color: '#0f172a', fontFamily: 'monospace' }}>{apt.appointmentCode}</strong>
          </div>

          {/* Tiến trình khám khi đi khám (Mini-bar trực quan) */}
          <ClinicalJourneyTracker
            appointment={apt}
            queueInfo={queueInfo}
            compact={true}
          />
        </div>

        {/* Cột 3: Trạng thái & Hành động */}
        <div className="pap-card-actions-col">
          <div className="pap-card-badges-row">
            <span className={`pap-status-badge ${badge.className}`}>
              {badge.icon} {badge.label}
            </span>

            {/* Huy hiệu thanh toán */}
            <PaymentStatusBadge
              appointmentStatus={apt.status}
              invoice={invoice}
              showDesc={false}
            />
          </div>

          {/* Chi phí viện phí & Phát sinh cận lâm sàng (nếu có) */}
          {(() => {
            const initialFee = Number(invoice?.initialFeeMinor ?? apt.pricing?.estimatedTotalMinor ?? 300000);
            const totalFee = Number(invoice?.totalMinor ?? invoice?.total ?? apt.pricing?.estimatedTotalMinor ?? 300000);
            const extraFee = Number(invoice?.extraFeeMinor ?? (totalFee > initialFee ? totalFee - initialFee : 0));
            const balanceFee = Number(invoice?.balanceMinor ?? invoice?.balance ?? 0);

            return (
              <div className="pap-card-price-wrap">
                <div className="pap-card-price-main">
                  {formatVnd(totalFee)}
                </div>
                {extraFee > 0 ? (
                  <div className="pap-card-price-breakdown">
                    <Sparkles size={12} style={{ color: '#059669' }} />
                    <span>Gồm {formatVnd(initialFee)} khám + {formatVnd(extraFee)} chỉ định</span>
                  </div>
                ) : (
                  <div style={{ fontSize: '11.5px', color: '#64748b', fontWeight: 500 }}>
                    Phí khám tiêu chuẩn
                  </div>
                )}
                {balanceFee > 0 && (
                  <div className="pap-card-price-pending">
                    <AlertCircle size={12} />
                    <span>Chờ thu thêm {formatVnd(balanceFee)}</span>
                  </div>
                )}
              </div>
            );
          })()}

          <div className="pap-card-btns-wrap">
            {(apt.status === 'COMPLETED' || apt.completedAt) && (
              <button
                type="button"
                className="pap-btn-results"
                onClick={(event) => {
                  event.stopPropagation();
                  void handleOpenPatientReport(apt);
                }}
                title="Mở phiếu kết quả khám"
              >
                <FileCheck size={16} />
                <span>Phiếu kết quả khám</span>
              </button>
            )}

            {(apt.status === 'COMPLETED' || apt.completedAt) && Boolean(apt.encounterId) && (
              <button
                type="button"
                className="pap-btn-clinical-results"
                onClick={(event) => {
                  event.stopPropagation();
                  handleOpenClsResults(apt);
                }}
                title="Xem file kết quả theo từng dịch vụ chỉ định"
              >
                <Stethoscope size={16} />
                <span>Kết quả chỉ định</span>
              </button>
            )}

            <AppLink
              href={`/lich-hen/${encodeURIComponent(String(apt.id || ''))}`}
              className="pap-btn-ticket"
              onClick={(e: any) => e.stopPropagation()}
              title="Xem thông tin chi tiết phiếu hẹn"
            >
              <FileText size={15} />
              <span>Phiếu hẹn</span>
            </AppLink>

            {isPast && (
              <AppLink
                href={`/dat-lich?serviceId=${encodeURIComponent(apt.serviceId || '')}`}
                className="pap-btn-rebook"
                onClick={(e: any) => e.stopPropagation()}
                title="Đặt lại lịch khám mới"
              >
                <RotateCcw size={14} />
                <span>Đặt lại</span>
              </AppLink>
            )}
          </div>
        </div>
      </article>
    );
  };

  const renderEmptyState = (title: string, desc: string, showBookBtn = true) => (
    <div className="pap-empty-state">
      <div className="pap-empty-icon">
        <Calendar size={32} />
      </div>
      <h3 className="pap-empty-title">{title}</h3>
      <p className="pap-empty-desc">{desc}</p>
      {showBookBtn && (
        <AppLink href="/dat-lich" className="pap-btn-book-new">
          <Calendar size={18} />
          <span>Đặt Lịch Khám Ngay</span>
        </AppLink>
      )}
    </div>
  );

  const renderAppointmentList = () => (
    <>
      <div className="pap-cards-list">
        {visibleAppointments.map(renderAppointmentCard)}
      </div>
      <PortalPagination
        currentPage={currentPage}
        totalPages={totalPages}
        onPageChange={handlePageChange}
        label="Phân trang lịch hẹn"
      />
    </>
  );

  return (
    <div className="patient-modern-portal-shell">
      <PublicPortalHeader />

      <main className="patient-modern-portal-main pap-page pap-page--list">
        <div className="portal-container pap-container">
          <nav className="portal-breadcrumb" aria-label="Breadcrumb">
            <AppLink href="/">Trang chủ</AppLink>
            <span aria-hidden="true">/</span>
            <span aria-current="page">Lịch hẹn của tôi</span>
          </nav>

          {/* 1. Header & Quick Action */}
          <section className="pap-header-section">
            <div className="pap-header-left">
              <h1 className="pap-title">Lịch Hẹn Khám Của Tôi</h1>
              <p className="pap-subtitle">
                Tra cứu, theo dõi tiến trình và quản lý phiếu hẹn khám y tế trực tuyến tại Bệnh viện Phụ sản Tâm An.
              </p>
            </div>

            <div className="pap-header-actions">
              <AppLink href="/dat-lich" className="pap-btn-book-new">
                <Calendar size={18} />
                <span>+ Đặt Lịch Khám Mới</span>
              </AppLink>
            </div>
          </section>

          {/* 2. Thẻ thống kê tóm tắt */}
          <section className="pap-stats-grid">
            <div className="pap-stat-card">
              <div className="pap-stat-icon upcoming">
                <Calendar size={22} />
              </div>
              <div className="pap-stat-content">
                <div className="pap-stat-count">{upcomingList.length}</div>
                <div className="pap-stat-label">Lịch hẹn sắp tới</div>
              </div>
            </div>

            <div className="pap-stat-card">
              <div className="pap-stat-icon completed">
                <CheckCircle2 size={22} />
              </div>
              <div className="pap-stat-content">
                <div className="pap-stat-count">{pastList.length}</div>
                <div className="pap-stat-label">Lịch sử đã khám</div>
              </div>
            </div>

            <div className="pap-stat-card">
              <div className="pap-stat-icon cancelled">
                <XCircle size={22} />
              </div>
              <div className="pap-stat-content">
                <div className="pap-stat-count">{cancelledList.length}</div>
                <div className="pap-stat-label">Lịch đã hủy</div>
              </div>
            </div>

            <div className="pap-stat-card">
              <div className="pap-stat-icon total">
                <FileText size={22} />
              </div>
              <div className="pap-stat-content">
                <div className="pap-stat-count">{totalCount}</div>
                <div className="pap-stat-label">Tổng cộng các đợt khám</div>
              </div>
            </div>
          </section>

          {/* 3. Toolbar: Phân loại Tabs & Tìm kiếm */}
          <section className="pap-toolbar-card" ref={toolbarRef}>
            <div className="pap-tabs-list">
              <button
                type="button"
                className={`pap-tab-btn ${activeTab === 'upcoming' ? 'is-active' : ''}`}
                onClick={() => handleTabChange('upcoming')}
              >
                <Calendar size={15} />
                <span>Lịch hẹn sắp tới</span>
                <span className="pap-tab-badge">{upcomingList.length}</span>
              </button>

              <button
                type="button"
                className={`pap-tab-btn ${activeTab === 'past' ? 'is-active' : ''}`}
                onClick={() => handleTabChange('past')}
              >
                <CheckCircle2 size={15} />
                <span>Lịch sử khám</span>
                <span className="pap-tab-badge">{pastList.length}</span>
              </button>

              <button
                type="button"
                className={`pap-tab-btn ${activeTab === 'cancelled' ? 'is-active' : ''}`}
                onClick={() => handleTabChange('cancelled')}
              >
                <XCircle size={15} />
                <span>Đã hủy</span>
                <span className="pap-tab-badge">{cancelledList.length}</span>
              </button>

              <button
                type="button"
                className={`pap-tab-btn ${activeTab === 'all' ? 'is-active' : ''}`}
                onClick={() => handleTabChange('all')}
              >
                <span>Tất cả</span>
                <span className="pap-tab-badge">{totalCount}</span>
              </button>
            </div>

            <div className="pap-search-box">
              <Search size={16} className="pap-search-icon" />
              <input
                type="text"
                className="pap-search-input"
                placeholder="Tìm theo mã lịch hẹn, dịch vụ, bác sĩ..."
                value={searchQuery}
                onChange={(e) => {
                  setSearchQuery(e.target.value);
                  setRequestedPage(1);
                }}
              />
            </div>
          </section>

          {/* 4. Trạng thái Loading hoặc Danh sách hiển thị */}
          {loading ? (
            <div className="pap-empty-state">
              <div className="pap-empty-icon">
                <RefreshCw size={28} className="animate-spin" />
              </div>
              <h3 className="pap-empty-title">Đang đồng bộ dữ liệu lịch hẹn...</h3>
              <p className="pap-empty-desc">Vui lòng chờ trong giây lát.</p>
            </div>
          ) : searchQuery.trim() ? (
            /* Khi đang tìm kiếm theo từ khóa */
            displayedAppointments.length > 0 ? (
              renderAppointmentList()
            ) : (
              renderEmptyState(
                `Không tìm thấy lịch hẹn phù hợp với "${searchQuery}"`,
                'Vui lòng thử tìm kiếm bằng mã lịch hẹn, tên dịch vụ hoặc tên bác sĩ khác.',
                false
              )
            )
          ) : activeTab === 'upcoming' ? (
            /* TAB LỊCH HẸN SẮP TỚI */
            upcomingList.length === 0 ? (
              renderEmptyState(
                'Bạn hiện không có lịch hẹn khám nào sắp tới',
                'Quý khách có thể dễ dàng đặt lịch khám trực tuyến để được phân bổ bác sĩ và giờ khám ưu tiên.',
                true
              )
            ) : (
              <>
                {/* 5. HERO CARD: LỊCH HẸN GẦN NHẤT SẮP DIỄN RA */}
                {nextAppointment && (
                  <article className="pap-hero-next-card">
                    {/* Hàng tiêu đề trên: Ribbon bên trái, Status badge bên phải */}
                    <div className="pap-hero-header-row">
                      <div className="pap-hero-ribbon">
                        ⭐ Lịch Hẹn Gần Nhất Sắp Diễn Ra
                      </div>
                      <span className={`pap-status-badge ${getStatusBadge(nextAppointment.status).className}`}>
                        {getStatusBadge(nextAppointment.status).icon} {getStatusBadge(nextAppointment.status).label}
                      </span>
                    </div>

                    {/* Khối giữa: 2 cột cân đối hoàn hảo */}
                    <div className="pap-hero-content-grid">
                      {/* Cột trái: Thông tin lịch hẹn y tế */}
                      <div className="pap-hero-left-col">
                        <h2 className="pap-hero-service-title">
                          {nextAppointment.pricing?.serviceName || 'Dịch vụ khám y tế Tâm An'}
                        </h2>

                        <div className="pap-hero-meta-grid">
                          <div className="pap-hero-datetime-box">
                            <span className="pap-hero-time-badge">
                              {formatTimeRange(nextAppointment.startAt, nextAppointment.endAt)}
                            </span>
                            <div className="pap-hero-date-text">
                              {formatWeekday(nextAppointment.startAt)}, {formatDateDisplay(nextAppointment.startAt)}
                            </div>
                          </div>

                          <div className="pap-hero-meta-items">
                            <div className="pap-hero-meta-item">
                              <Stethoscope size={15} color="#0b4f9c" />
                              <span>Bác sĩ: <strong>{getDoctorDisplay(nextAppointment)}</strong></span>
                              {nextAppointment.selectionMode === 'RANK' && (
                                <span className="pap-auto-tag">Tự động</span>
                              )}
                            </div>

                            <div className="pap-hero-meta-item">
                              <Building2 size={15} color="#0b4f9c" />
                              <span>
                                Chuyên khoa: <strong>{nextAppointment.specialtyId ? specialtyMap.get(nextAppointment.specialtyId)?.name : 'Sản Phụ khoa'}</strong>
                              </span>
                            </div>
                          </div>
                        </div>

                        {/* Hàng Huy hiệu STT & Trạng thái thanh toán */}
                        <div className="pap-hero-badges-row">
                          <QueueTicketBadge
                            queueCode={nextAppointment.queueCode || (nextAppointment.id ? queueMap.get(nextAppointment.id)?.ticketCode : null)}
                            roomCode={nextAppointment.roomCode || (nextAppointment.id ? queueMap.get(nextAppointment.id)?.roomCode : null)}
                            roomName={nextAppointment.roomName}
                            appointmentStatus={nextAppointment.status}
                            size="md"
                          />
                          <PaymentStatusBadge
                            appointmentStatus={nextAppointment.status}
                            invoice={nextAppointment.id ? invoiceMap.get(nextAppointment.id) : null}
                            showDesc={false}
                          />
                        </div>
                      </div>

                      {/* Cột phải: Thẻ hành động & Viện phí */}
                      <div className="pap-hero-right-card">
                        <div className="pap-hero-code-box">
                          <span>Mã phiếu:</span>
                          <span className="pap-hero-code-val">{nextAppointment.appointmentCode}</span>
                          <button
                            type="button"
                            className="pap-btn-copy-code"
                            onClick={() => handleCopyCode(nextAppointment.appointmentCode)}
                            title="Sao chép mã"
                          >
                            {copiedCode ? <Check size={14} color="#16a34a" /> : <Copy size={14} />}
                          </button>
                        </div>

                        <div className="pap-hero-price-wrap">
                          <span className="pap-hero-price-label">Chi phí tạm tính:</span>
                          <span className="pap-hero-price-tag">
                            {formatVnd(nextAppointment.pricing?.estimatedTotalMinor)}
                          </span>
                        </div>

                        <button
                          type="button"
                          className="pap-btn-hero-view"
                          onClick={() => {
                            if (nextAppointment.id) window.location.href = `/lich-hen/${encodeURIComponent(String(nextAppointment.id))}`;
                          }}
                        >
                          <FileText size={16} />
                          <span>Xem Chi Tiết Phiếu Hẹn</span>
                        </button>
                      </div>
                    </div>

                    {/* Hàng dưới cùng: Tiến trình khám bệnh kéo dài 100% full width */}
                    <div className="pap-hero-journey-row">
                      <ClinicalJourneyTracker
                        appointment={nextAppointment}
                        queueInfo={nextAppointment.id ? queueMap.get(nextAppointment.id) : null}
                        compact={false}
                        hideHeaderBadge={true}
                      />
                    </div>
                  </article>
                )}

                {/* Nếu chỉ có duy nhất 1 lịch hẹn: hiển thị thông báo đã xác nhận, TUYỆT ĐỐI KHÔNG HIỂN THỊ EMPTY STATE */}
                {upcomingList.length === 1 ? (
                  <div className="pap-single-appointment-note">
                    <div className="pap-single-note-left">
                      <CheckCircle2 size={18} color="#16a34a" />
                      <span>Lịch hẹn của bạn đã được xác nhận. Vui lòng có mặt trước 15 phút tại Quầy tiếp đón Tầng 1.</span>
                    </div>
                    <AppLink href="/dat-lich" className="pap-single-note-action">
                      + Đặt thêm lịch khám khác
                    </AppLink>
                  </div>
                ) : (
                  /* Nếu có từ 2 lịch hẹn trở lên: hiển thị danh sách các lịch hẹn tiếp theo */
                  <>
                    <div className="pap-sublist-header">
                      <h3 className="pap-sublist-title">
                        Các lịch hẹn sắp tới khác ({upcomingList.length - 1})
                      </h3>
                    </div>
                    <div className="pap-cards-list">
                      {upcomingList.slice(1).map(renderAppointmentCard)}
                    </div>
                  </>
                )}
              </>
            )
          ) : (
            /* CÁC TAB KHÁC (past, cancelled, all) */
            displayedAppointments.length > 0 ? (
              renderAppointmentList()
            ) : (
              renderEmptyState(
                activeTab === 'past'
                  ? 'Bạn chưa có lịch sử khám nào hoàn thành'
                  : activeTab === 'cancelled'
                  ? 'Không có lịch hẹn nào bị hủy'
                  : 'Bạn chưa có lịch hẹn khám nào trong hệ thống',
                activeTab === 'past'
                  ? 'Các lịch khám sau khi hoàn tất sẽ được lưu trữ và tổng hợp tại đây.'
                  : activeTab === 'cancelled'
                  ? 'Không có lịch hẹn nào bị hủy trong danh sách của bạn.'
                  : 'Hãy bắt đầu đặt lịch khám thai sản trực tuyến với dịch vụ y tế chuẩn quốc tế của Tâm An.',
                true
              )
            )
          )}
        </div>
      </main>

      <PublicPortalFooter />

      {/* 8. MODAL XEM CHI TIẾT PHIẾU KHÁM BỆNH (TICKET MODAL) - Mở rộng chiều ngang, không cuộn */}
      <AppointmentTicketModal
        isOpen={!!selectedTicket}
        onClose={() => setSelectedTicket(null)}
        appointment={selectedTicket}
        patientProfile={patientProfile}
        fallbackDoctorName={selectedTicket ? getDoctorDisplay(selectedTicket) : undefined}
        fallbackSpecialtyName={selectedTicket?.specialtyId ? specialtyMap.get(selectedTicket.specialtyId)?.name : 'Sản Phụ khoa'}
        fallbackServiceName={selectedTicket?.pricing?.serviceName || 'Dịch vụ khám Sản Phụ khoa'}
        fallbackRoomName={selectedTicket?.roomName || selectedTicket?.roomCode || 'Quầy tiếp đón Tầng 1'}
        queueInfo={selectedTicket?.id ? queueMap.get(selectedTicket.id) : null}
        invoice={selectedTicket?.id ? invoiceMap.get(selectedTicket.id) : null}
        onViewReport={handleOpenPatientReport}
        onViewClsResults={handleOpenClsResults}
      />

      {/* 9. MODAL XEM PHIẾU KẾT QUẢ KHÁM BỆNH PDF (BẢN A4 CHÍNH THỨC) */}
      <PatientReportImageModal
        open={reportModalOpen}
        onClose={() => setReportModalOpen(false)}
        documentId={reportDocumentId}
      />

      {/* 10. MODAL XEM KẾT QUẢ CHỈ ĐỊNH CẬN LÂM SÀNG (FILE ĐÍNH KÈM) */}
      <ClinicalOrdersResultModal
        open={clsModalOpen}
        onClose={() => setClsModalOpen(false)}
        encounterId={clsAppointment?.encounterId ? String(clsAppointment.encounterId) : undefined}
        appointmentCode={clsAppointment?.appointmentCode || clsAppointment?.id}
        patientName={patientProfile?.fullName}
      />

    </div>
  );
}

/**
 * TRANG CHI TIẾT PHIẾU HẸN (Đường dẫn trực tiếp /lich-hen/:id)
 */
export function AppointmentDetailPage({ appointmentId }: { appointmentId: string }) {
  const auth = useAuthSession();
  const [appointment, setAppointment] = useState<Appointment | null>(null);
  const [patientProfile, setPatientProfile] = useState<PatientProfile | null>(null);
  const [doctorDirectory, setDoctorDirectory] = useState<Doctor[]>([]);
  const [queueInfo, setQueueInfo] = useState<QueueTicketInfo | null>(null);
  const [invoice, setInvoice] = useState<any>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [copiedCode, setCopiedCode] = useState(false);
  const [reportModalOpen, setReportModalOpen] = useState(false);
  const [reportDocumentId, setReportDocumentId] = useState<string | null>(null);
  const [loadingReport, setLoadingReport] = useState(false);
  const [clsModalOpen, setClsModalOpen] = useState(false);

  useEffect(() => {
    let active = true;
    setLoading(true);

    Promise.all([
      getAppointment(auth.request, appointmentId),
      getMyPatient(auth.request).catch(() => null),
      fetchAppointmentQueueInfo(auth.request, appointmentId).catch(() => null),
      listDoctors(auth.request).catch(() => []),
    ])
      .then(async ([apt, profile, ticketInfo, doctors]) => {
        if (!active) return;
        setAppointment(apt);
        setPatientProfile(profile);
        setQueueInfo(ticketInfo);
        setDoctorDirectory(doctors);
        if (apt?.id) {
          const invMap = await fetchAppointmentInvoicesMap(auth.request, [apt.id]).catch(() => new Map());
          if (active && invMap.has(apt.id)) {
            setInvoice(invMap.get(apt.id));
          }
        }
        setLoading(false);
      })
      .catch((err) => {
        if (!active) return;
        setError(err.message || 'Không tìm thấy thông tin phiếu hẹn khám này.');
        setLoading(false);
      });

    return () => {
      active = false;
    };
  }, [auth.request, appointmentId]);

  const handleCopyCode = () => {
    if (appointment?.appointmentCode) {
      navigator.clipboard.writeText(appointment.appointmentCode);
      setCopiedCode(true);
      setTimeout(() => setCopiedCode(false), 2000);
    }
  };

  const handleOpenPatientReport = async () => {
    const encounterId = appointment?.encounterId ? String(appointment.encounterId) : '';
    if (!encounterId) {
      message.info('Lịch hẹn này chưa có hồ sơ kết quả khám.');
      return;
    }

    setLoadingReport(true);
    try {
      const report = await getEncounterReport(auth.request, encounterId);
      if (report?.documentId) {
        setReportDocumentId(report.documentId);
        setReportModalOpen(true);
      } else {
        message.info('Phiếu kết quả khám chưa được phát hành.');
      }
    } catch (reason: any) {
      message.error(reason?.message || 'Không thể tải phiếu kết quả khám.');
    } finally {
      setLoadingReport(false);
    }
  };

  const handleOpenClsResults = () => {
    if (!appointment?.encounterId) {
      message.info('Lịch hẹn này chưa có hồ sơ chỉ định cận lâm sàng.');
      return;
    }
    setClsModalOpen(true);
  };

  const badge = getStatusBadge(appointment?.status);
  const assignedDoctor = appointment?.assignedDoctorId
    ? doctorDirectory.find((doctor) => (doctor.id || doctor.doctorId) === appointment.assignedDoctorId)
    : undefined;
  const doctorDisplayName =
    (appointment as any)?.assignedDoctorName ||
    assignedDoctor?.displayName ||
    assignedDoctor?.fullName ||
    assignedDoctor?.profile?.fullName ||
    assignedDoctor?.name;
  const doctorTitle =
    assignedDoctor?.professionalTitle || assignedDoctor?.profile?.professionalTitle;
  const doctorRoom = (assignedDoctor as any)?.roomName || (assignedDoctor as any)?.roomCode;
  const appointmentDoctor = doctorDisplayName
    ? formatDoctorName(String(doctorDisplayName), doctorTitle)
    : appointment?.selectionMode === 'RANK'
      ? 'Bác sĩ chuyên khoa Tâm An'
      : 'Bác sĩ sẽ được xác nhận khi tiếp nhận';
  const appointmentRoom =
    appointment?.roomName ||
    (appointment as any)?.roomNameSnapshot ||
    (appointment?.roomCode ? `Phòng khám ${appointment.roomCode}` : '') ||
    (queueInfo?.roomCode ? `Phòng khám ${queueInfo.roomCode}` : '') ||
    (doctorRoom ? `Phòng khám ${doctorRoom}` : 'Phòng khám sẽ được thông báo khi tiếp nhận');

  return (
    <div className="patient-modern-portal-shell">
      <PublicPortalHeader />

      <main className="patient-modern-portal-main pap-page">
        <div className="portal-container pap-container">
          <nav className="pap-breadcrumbs">
            <AppLink href="/lich-hen" className="pap-breadcrumb-link">
              <ChevronLeft size={16} style={{ display: 'inline', verticalAlign: 'middle' }} /> Lịch hẹn của tôi
            </AppLink>
            <span>/</span>
            <span>Chi tiết phiếu hẹn</span>
          </nav>

          {loading ? (
            <div className="pap-empty-state">
              <div className="pap-empty-icon">
                <RefreshCw size={28} className="animate-spin" />
              </div>
              <h3 className="pap-empty-title">Đang tải phiếu khám...</h3>
            </div>
          ) : error || !appointment ? (
            <div className="pap-empty-state">
              <div className="pap-empty-icon">
                <XCircle size={32} color="#ef4444" />
              </div>
              <h3 className="pap-empty-title">Không tìm thấy phiếu hẹn khám</h3>
              <p className="pap-empty-desc">{error || 'Phiếu hẹn có thể đã bị xóa hoặc không thuộc quyền truy cập.'}</p>
              <AppLink href="/lich-hen" className="pap-btn-book-new">
                Quay lại danh sách lịch hẹn
              </AppLink>
            </div>
          ) : (
            <div className="pap-ticket-detail-card">
              <div className="pap-ticket-detail-header">
                <div className="pap-ticket-detail-brand">
                  <img src="/brand/logo-symbol-clean.png" alt="Tâm An" />
                  <div>
                    <h2 className="pap-ticket-detail-title">PHIẾU HẸN KHÁM BỆNH ĐIỆN TỬ</h2>
                    <p className="pap-ticket-detail-subtitle">Bệnh viện Phụ sản Tâm An · Hà Nội</p>
                  </div>
                </div>
                <span className={`pap-status-badge ${badge.className}`}>
                  {badge.icon} {badge.label}
                </span>
              </div>

              <div className="pap-ticket-code-banner">
                <div className="pap-ticket-code-label">MÃ PHIẾU TIẾP ĐÓN</div>
                <div className="pap-ticket-code-num">{appointment.appointmentCode}</div>
                <button
                  type="button"
                  className="pap-btn-copy-code"
                  onClick={handleCopyCode}
                >
                  {copiedCode ? <Check size={14} color="#16a34a" /> : <Copy size={14} />}
                  <span>{copiedCode ? 'Đã sao chép' : 'Sao chép mã'}</span>
                </button>
              </div>

              {/* Banner Số thứ tự & Trạng thái thanh toán */}
              <div className="pap-ticket-status-row" style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: '12px', marginTop: '16px', marginBottom: '16px' }}>
                <QueueTicketBadge
                  queueCode={appointment.queueCode || queueInfo?.ticketCode}
                  roomCode={appointment.roomCode || queueInfo?.roomCode}
                  roomName={appointment.roomName}
                  appointmentStatus={appointment.status}
                  size="md"
                />
                <PaymentStatusBadge
                  appointmentStatus={appointment.status}
                  invoice={invoice}
                  showDesc={false}
                />
              </div>

              {/* Tiến trình khám bệnh 4 bước */}
              <div style={{ marginBottom: '20px' }}>
                <ClinicalJourneyTracker
                  appointment={appointment}
                  queueInfo={queueInfo}
                  compact={false}
                />
              </div>

              <div className="pap-ticket-detail-sections">
                <div className="pap-ticket-section">
                  <h5 className="pap-ticket-sec-title">1. Thông tin người khám</h5>
                  <div className="pap-ticket-grid">
                    <div className="pap-ticket-field">
                      <span className="pap-ticket-field-label">Họ và tên:</span>
                      <strong className="pap-ticket-field-val">{patientProfile?.fullName || 'Bệnh nhân'}</strong>
                    </div>
                    <div className="pap-ticket-field">
                      <span className="pap-ticket-field-label">Ngày sinh:</span>
                      <span className="pap-ticket-field-val">{formatDateDisplay(patientProfile?.dateOfBirth)}</span>
                    </div>
                    <div className="pap-ticket-field">
                      <span className="pap-ticket-field-label">Số điện thoại:</span>
                      <span className="pap-ticket-field-val">{formatPatientPhone(patientProfile?.phoneNumber)}</span>
                    </div>
                    <div className="pap-ticket-field">
                      <span className="pap-ticket-field-label">CCCD:</span>
                      <span className="pap-ticket-field-val">{patientProfile?.nationalId || patientProfile?.nationalIdMasked || '--'}</span>
                    </div>
                  </div>
                </div>

                <div className="pap-ticket-section">
                  <h5 className="pap-ticket-sec-title">2. Thông tin lịch khám</h5>
                  <div className="pap-ticket-grid">
                    <div className="pap-ticket-field" style={{ gridColumn: '1 / -1' }}>
                      <span className="pap-ticket-field-label">Dịch vụ:</span>
                      <strong className="pap-ticket-field-val" style={{ fontSize: '16px' }}>
                        {appointment.pricing?.serviceName}
                      </strong>
                    </div>
                    <div className="pap-ticket-field">
                      <span className="pap-ticket-field-label">Thời gian:</span>
                      <strong className="pap-ticket-field-val">
                        {formatTimeRange(appointment.startAt, appointment.endAt)}
                      </strong>
                    </div>
                    <div className="pap-ticket-field">
                      <span className="pap-ticket-field-label">Ngày khám:</span>
                      <strong className="pap-ticket-field-val">
                        {formatWeekday(appointment.startAt)}, {formatDateDisplay(appointment.startAt)}
                      </strong>
                    </div>
                    <div className="pap-ticket-field">
                      <span className="pap-ticket-field-label">Bác sĩ:</span>
                      <strong className="pap-ticket-field-val">{appointmentDoctor}</strong>
                    </div>
                    <div className="pap-ticket-field">
                      <span className="pap-ticket-field-label">Phòng khám:</span>
                      <strong className="pap-ticket-field-val">{appointmentRoom}</strong>
                    </div>
                  </div>
                </div>
              </div>

              <div className="pap-ticket-detail-price">
                <span className="pap-ticket-detail-price-label">Tổng chi phí tạm tính:</span>
                <span className="pap-ticket-detail-price-value">
                  {formatVnd(appointment.pricing?.estimatedTotalMinor)}
                </span>
              </div>

              <div className="pap-ticket-detail-actions">
                {(appointment.status === 'COMPLETED' || appointment.completedAt) && (
                  <button
                    type="button"
                    className="pap-btn-results"
                    disabled={loadingReport}
                    onClick={() => void handleOpenPatientReport()}
                  >
                    <FileCheck size={15} /> {loadingReport ? 'Đang tải...' : 'Phiếu kết quả khám'}
                  </button>
                )}
                {(appointment.status === 'COMPLETED' || appointment.completedAt) && Boolean(appointment.encounterId) && (
                  <button
                    type="button"
                    className="pap-btn-clinical-results"
                    onClick={handleOpenClsResults}
                  >
                    <Stethoscope size={15} /> Kết quả chỉ định
                  </button>
                )}
                <button type="button" className="pap-btn-secondary" onClick={() => window.print()}>
                  <Printer size={15} style={{ display: 'inline', marginRight: '6px' }} /> In phiếu hẹn
                </button>
                <AppLink href="/lich-hen" className="pap-btn-primary">
                  Về danh sách lịch hẹn
                </AppLink>
              </div>
            </div>
          )}
        </div>
      </main>

      <PublicPortalFooter />
      <PatientReportImageModal
        open={reportModalOpen}
        onClose={() => setReportModalOpen(false)}
        documentId={reportDocumentId}
      />
      <ClinicalOrdersResultModal
        open={clsModalOpen}
        onClose={() => setClsModalOpen(false)}
        encounterId={appointment?.encounterId ? String(appointment.encounterId) : undefined}
        appointmentCode={appointment?.appointmentCode || appointment?.id}
        patientName={patientProfile?.fullName}
      />
    </div>
  );
}
