import {
  LeftOutlined,
  ReloadOutlined,
  RightOutlined,
  UserAddOutlined,
} from '@ant-design/icons';
import {
  Alert,
  App as AntApp,
  Button,
  ConfigProvider,
  DatePicker,
  Select,
  Skeleton,
} from 'antd';
import viVN from 'antd/locale/vi_VN';
import dayjs from 'dayjs';
import 'dayjs/locale/vi';
import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { useAuthSession } from '../../../app/AuthSessionProvider';
import { navigate } from '../../../app/navigation';
import { ApiError } from '../../../services/api';
import { listMyAvailability } from '../../../services/doctor';
import {
  openReceptionCase,
  listReceptionInvoices,
} from '../../../services/operations';
import {
  cancelAppointment,
  checkInAppointment,
  collectCash,
  createReceptionVnpayAttempt,
  createWalkInAppointment,
  fetchCatalog,
  fetchDayAppointments,
  loadPatientWorkspace,
  refreshAppointment,
  searchDesk,
  fetchPatientDetails,
  toInvoice,
  type AppointmentSource,
  type AppointmentStatus,
  type DeskAppointment,
  type DeskInvoice,
  type DeskCatalog,
  type DeskPatient,
  type PatientMap,
  type WalkInInput,
} from '../../../services/receptionDesk';
import {
  COMPLETED_VNPAY_RETURN_KEY,
  PENDING_VNPAY_RETURN_KEY,
  readVnpayContext,
  type VnpayReturnContext,
} from '../../../services/vnpayReturn';
import { AppointmentDrawer } from '../components/AppointmentDrawer';
import { AppointmentTable } from '../components/AppointmentTable';
import { PatientSearchBar } from '../components/PatientSearchBar';
import { SearchResults } from '../components/SearchResults';
import { StatsStrip } from '../components/StatsStrip';
import { RoomDoctorSchedule, type RoomDoctorShift } from '../components/RoomDoctorSchedule';
import { WalkInModal } from '../components/WalkInModal';
import { UserChip } from '../../../shared/components/navigation/UserChip';
import { PortalBrand } from '../../../shared/components/portal/PortalBrand';
import { loadReceptionistAvatar } from '../../../services/profileImages';
import { ReceptionWorkBell } from '../components/ReceptionWorkBell';
import type { Item as ReceptionWorkItem } from '../components/ReceptionCaseWork';
import { useReceptionRealtime } from '../hooks/useReceptionRealtime';
import { clinicDate, sortByStart, sourceMeta } from '../utils/appointmentMeta';
import './receptionist-workspace.css';

dayjs.locale('vi');

interface SearchState {
  found: DeskPatient[];
  patients: PatientMap;
  appointments: DeskAppointment[];
}
const errText = (e: unknown) =>
  e instanceof ApiError || e instanceof Error
    ? e.message
    : 'Có lỗi xảy ra, vui lòng thử lại.';

function Desk() {
  const { message, modal } = AntApp.useApp();
  const auth = useAuthSession();
  const { request } = auth;

  const [vnpayReturnContext] = useState<VnpayReturnContext | null>(() => {
    return readVnpayContext(COMPLETED_VNPAY_RETURN_KEY);
  });
  const [vnpayPrintAppointment, setVnpayPrintAppointment] =
    useState<DeskAppointment | null>(null);

  useEffect(() => {
    if (vnpayReturnContext)
      window.sessionStorage.removeItem(COMPLETED_VNPAY_RETURN_KEY);
  }, [vnpayReturnContext]);

  const [catalog, setCatalog] = useState<DeskCatalog | null>(null);
  const [rows, setRows] = useState<DeskAppointment[]>([]);
  const [loadedDate, setLoadedDate] = useState('');
  const [patients, setPatients] = useState<PatientMap>(() =>
    vnpayReturnContext?.patient
      ? { [vnpayReturnContext.patient.id]: vnpayReturnContext.patient }
      : {},
  );
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [query, setQuery] = useState(
    () => vnpayReturnContext?.page.query ?? '',
  );
  const [search, setSearch] = useState<SearchState | null>(null);
  const [searching, setSearching] = useState(false);
  const [workCase, setWorkCase] = useState<ReceptionWorkItem | null>(null);
  const caseSelectionSequence = useRef(0);
  const [resetSignal, setResetSignal] = useState(0);
  const [targetAppointmentId, setTargetAppointmentId] = useState<string | null>(
    null,
  );
  const skipSearchRef = useRef(false);
  const [room, setRoom] = useState(
    () => vnpayReturnContext?.page.room ?? 'ALL',
  );
  const [date, setDate] = useState(() =>
    vnpayReturnContext?.page.date
      ? dayjs(vnpayReturnContext.page.date)
      : dayjs(clinicDate.format(Date.now())),
  );
  const [now, setNow] = useState(Date.now);
  const [doctorId, setDoctorId] = useState<string>();
  const [status, setStatus] = useState<AppointmentStatus | undefined>(
    () => vnpayReturnContext?.page.status as AppointmentStatus | undefined,
  );
  const [source, setSource] = useState<AppointmentSource | undefined>(
    () => vnpayReturnContext?.page.source as AppointmentSource | undefined,
  );
  const [openId, setOpenId] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [reload, setReload] = useState(0);
  const [shiftReload, setShiftReload] = useState(0);
  const [shiftDay, setShiftDay] = useState<{ date: string; shifts: RoomDoctorShift[]; failed: boolean }>();
  const [walkInOpen, setWalkInOpen] = useState(false);
  const [walkInContext, setWalkInContext] = useState<{ date: string; room?: string }>();
  const [avatarPreview, setAvatarPreview] = useState<string | null>(null);

  useEffect(() => {
    let active = true;
    void loadReceptionistAvatar(auth.stream, auth.request).then((url) => {
      if (active) setAvatarPreview(url);
      else if (url?.startsWith('blob:')) URL.revokeObjectURL(url);
    }).catch(() => undefined);
    return () => { active = false; };
  }, [auth.stream, auth.request]);
  useEffect(() => () => {
    if (avatarPreview?.startsWith('blob:')) URL.revokeObjectURL(avatarPreview);
  }, [avatarPreview]);

  const dateStr = date.format('YYYY-MM-DD');
  const today = clinicDate.format(now);
  const allRooms = room === 'ALL';
  const trimmed = query.trim();

  useEffect(() => {
    const timer = window.setInterval(() => setNow(Date.now()), 15_000);
    return () => window.clearInterval(timer);
  }, []);

  useEffect(() => {
    if (allRooms || !catalog) return;
    let live = true;
    setShiftDay(undefined);
    const from = `${dateStr}T00:00:00+07:00`;
    const to = `${dayjs(dateStr).add(1, 'day').format('YYYY-MM-DD')}T00:00:00+07:00`;
    // Doctors can cover different rooms by date. Use the room on the effective shift.
    Promise.allSettled(catalog.doctors.map(async (doctor) => {
      const { intervals } = await listMyAvailability(request, doctor.id, from, to);
      return intervals.map((interval) => ({ ...interval, doctorId: doctor.id, doctorName: doctor.name }));
    })).then((results) => {
      if (!live) return;
      const shifts = results.flatMap((result) => result.status === 'fulfilled' ? result.value : []);
      shifts.sort((first, second) => Date.parse(first.startAt) - Date.parse(second.startAt));
      setShiftDay({ date: dateStr, shifts, failed: results.some((result) => result.status === 'rejected') });
    });
    return () => { live = false; };
  }, [allRooms, catalog, dateStr, request, shiftReload]);

  // User display info
  const userEmail = auth.user?.email || 'reception.hoangyen@antam.local';
  const userName = userEmail.split('@')[0];

  // Khóa lịch sử trình duyệt khi đang ở Bàn tiếp đón Lễ tân:
  // Ngăn chặn nút Back trên trình duyệt hoặc thao tác vuốt quay lại trang Cổng bệnh nhân
  useEffect(() => {
    const currentUrl = window.location.href;
    window.history.pushState(null, '', currentUrl);

    const handlePopState = () => {
      // Giữ nguyên trạng thái ở bàn tiếp đón, ngăn không cho back ra trang bệnh nhân
      window.history.pushState(null, '', currentUrl);
    };

    window.addEventListener('popstate', handlePopState);
    return () => {
      window.removeEventListener('popstate', handlePopState);
    };
  }, []);

  const handleLogout = async () => {
    try {
      await auth.signOut();
      navigate('/dang-nhap', { replace: true });
    } catch {
      navigate('/dang-nhap', { replace: true });
    }
  };

  useEffect(() => {
    fetchCatalog(request)
      .then(setCatalog)
      .catch((e) => setError(errText(e)));
  }, [request]);

  useEffect(() => {
    if (!catalog) return;
    let live = true;
    setLoading(true);
    setError('');
    fetchDayAppointments(request, catalog, dateStr)
      .then((r) => {
        if (live) {
          setRows(r.rows);
          setLoadedDate(dateStr);
          setPatients((cur) => ({ ...cur, ...r.patients }));
        }
      })
      .catch((e) => {
        if (live) setError(errText(e));
      })
      .finally(() => {
        if (live) setLoading(false);
      });
    return () => {
      live = false;
    };
  }, [request, catalog, dateStr, reload]);

  // ─── TÍCH HỢP SSE REALTIME STREAM (ĐỒNG BỘ 2 CHIỀU TỨC THÌ) ───────────────
  useReceptionRealtime({
    selectedDateStr: dateStr,
    streamFn: auth.stream,
    onNewAppointment: async () => {
      // Khi có bệnh nhân vừa đặt lịch mới, tải lại danh sách và các chỉ số StatsStrip ngay tức thì
      setReload((n) => n + 1);
    },
    onAppointmentUpdate: (evt) => {
      // 1. Cập nhật bảng rows chính
      setRows((cur) =>
        cur.map((a) => {
          if (a.id === evt.appointmentId) {
            return {
              ...a,
              status: (evt.status as AppointmentStatus) || a.status,
              startedAt:
                evt.status === 'IN_CLINICAL_CARE'
                  ? evt.clinicalStartedAt ||
                    a.startedAt ||
                    new Date().toISOString()
                  : evt.clinicalStartedAt || a.startedAt,
              completedAt:
                evt.status === 'COMPLETED'
                  ? evt.completedAt || a.completedAt || new Date().toISOString()
                  : evt.completedAt || a.completedAt,
              queueCode: evt.ticketCode || a.queueCode,
              roomCode: evt.roomCode || a.roomCode,
              roomName: evt.roomName || a.roomName,
              updatedAt: evt.updatedAt || a.updatedAt,
            };
          }
          return a;
        }),
      );

      // 2. Cập nhật kết quả tìm kiếm bệnh nhân (SearchResults / PatientCard) tức thì
      setSearch((cur) => {
        if (!cur) return null;
        return {
          ...cur,
          appointments: cur.appointments.map((a) => {
            if (a.id === evt.appointmentId) {
              return {
                ...a,
                status: (evt.status as AppointmentStatus) || a.status,
                startedAt:
                  evt.status === 'IN_CLINICAL_CARE'
                    ? evt.clinicalStartedAt ||
                      a.startedAt ||
                      new Date().toISOString()
                    : evt.clinicalStartedAt || a.startedAt,
                completedAt:
                  evt.status === 'COMPLETED'
                    ? evt.completedAt ||
                      a.completedAt ||
                      new Date().toISOString()
                    : evt.completedAt || a.completedAt,
                queueCode: evt.ticketCode || a.queueCode,
                roomCode: evt.roomCode || a.roomCode,
                roomName: evt.roomName || a.roomName,
                updatedAt: evt.updatedAt || a.updatedAt,
              };
            }
            return a;
          }),
        };
      });

      // 3. Cập nhật Drawer chi tiết nếu đang mở
      setOpenAppointment((cur) => {
        if (cur && cur.id === evt.appointmentId) {
          return {
            ...cur,
            status: (evt.status as AppointmentStatus) || cur.status,
            startedAt:
              evt.status === 'IN_CLINICAL_CARE'
                ? evt.clinicalStartedAt ||
                  cur.startedAt ||
                  new Date().toISOString()
                : evt.clinicalStartedAt || cur.startedAt,
            completedAt:
              evt.status === 'COMPLETED'
                ? evt.completedAt || cur.completedAt || new Date().toISOString()
                : evt.completedAt || cur.completedAt,
            queueCode: evt.ticketCode || cur.queueCode,
            roomCode: evt.roomCode || cur.roomCode,
            roomName: evt.roomName || cur.roomName,
            updatedAt: evt.updatedAt || cur.updatedAt,
          };
        }
        return cur;
      });

      // 4. Đồng bộ hóa đơn phát sinh & trạng thái thanh toán in-place tức thì
      if (
        evt.eventType === 'appointment.order_created' ||
        evt.eventType === 'appointment.order_deleted' ||
        evt.eventType === 'appointment.invoice_updated' ||
        evt.eventType === 'appointment.clinical_started'
      ) {
        const syncInvoices = async () => {
          try {
            const isMatch = (a: DeskAppointment) =>
              a.id === evt.appointmentId ||
              a.code === evt.appointmentId ||
              Boolean(
                evt.appointmentCode &&
                (a.id === evt.appointmentCode ||
                  a.code === evt.appointmentCode),
              );

            let targetId = evt.appointmentId;
            setRows((cur) => {
              const matched = cur.find(isMatch);
              if (matched?.id) targetId = matched.id;
              return cur;
            });

            const rawInvs = await listReceptionInvoices(request, {
              appointmentId: targetId,
            }).catch(() => []);
            const deskInvs = rawInvs
              .map((inv) =>
                toInvoice(inv as Record<string, unknown> | undefined),
              )
              .filter((inv): inv is DeskInvoice => inv !== null);
            const baseInvoice =
              deskInvs.find((i) => i.type === 'BASE') ?? deskInvs[0] ?? null;
            const suppInvoice =
              deskInvs.find((i) => i.type === 'SUPPLEMENTARY') ?? null;

            const updateInvoicesInApp = (
              app: DeskAppointment,
            ): DeskAppointment => ({
              ...app,
              invoice: baseInvoice ?? app.invoice,
              supplementaryInvoice: suppInvoice,
              invoices: deskInvs,
            });

            setRows((cur) =>
              cur.map((a) => (isMatch(a) ? updateInvoicesInApp(a) : a)),
            );
            setSearch((cur) => {
              if (!cur) return null;
              return {
                ...cur,
                appointments: cur.appointments.map((a) =>
                  isMatch(a) ? updateInvoicesInApp(a) : a,
                ),
              };
            });
            setOpenAppointment((cur) =>
              cur && isMatch(cur) ? updateInvoicesInApp(cur) : cur,
            );

            // Search results are a separate snapshot from the day list. When
            // the receptionist is looking up a patient, refresh that snapshot
            // as well so a newly-created supplementary invoice appears in the
            // open PatientCard without requiring a browser reload.
            if (trimmed.length >= 2 && catalog) {
              const refreshedSearch = await searchDesk(
                request,
                catalog,
                trimmed,
              );
              setSearch(refreshedSearch);
            }

            // Also refresh the day list. Its enrich() pass repairs any
            // supplementary invoice that was created before all order rows
            // were visible to the receptionist.
            setReload((current) => current + 1);
          } catch (invErr) {
            console.warn('Lỗi đồng bộ hóa đơn realtime:', invErr);
          }
        };

        void syncInvoices();
        setTimeout(() => void syncInvoices(), 350);
      }
    },
    onRefetch: () => {
      setReload((n) => n + 1);
    },
  });

  useEffect(() => {
    if (!catalog || trimmed.length < 2) {
      setSearch(null);
      return;
    }
    if (skipSearchRef.current) {
      skipSearchRef.current = false;
      return;
    }
    let live = true;
    setSearching(true);
    searchDesk(request, catalog, trimmed)
      .then((r) => {
        if (live) setSearch(r);
      })
      .catch((e) => {
        if (live) {
          setSearch({ found: [], patients: {}, appointments: [] });
          message.error(errText(e));
        }
      })
      .finally(() => {
        if (live) setSearching(false);
      });
    return () => {
      live = false;
    };
  }, [request, catalog, trimmed, message]);

  const obgynRows = useMemo(() => {
    if (loadedDate !== dateStr) return [];
    const codes = new Set((catalog?.rooms ?? []).map((r) => r.code));
    return rows.filter((a) => codes.has(a.roomCode));
  }, [rows, catalog, dateStr, loadedDate]);

  const dayRoomList = useMemo(
    () => obgynRows.filter((a) => room === 'ALL' || a.roomCode === room),
    [obgynRows, room],
  );

  const sourceRows = useMemo(
    () => source ? dayRoomList.filter((appointment) => appointment.source === source) : dayRoomList,
    [dayRoomList, source],
  );
  const doctorRows = useMemo(
    () => doctorId ? sourceRows.filter((appointment) => appointment.doctorId === doctorId) : sourceRows,
    [sourceRows, doctorId],
  );
  const tableData = useMemo(
    () => sortByStart(status ? doctorRows.filter((appointment) => appointment.status === status) : doctorRows),
    [doctorRows, status],
  );
  const shiftResult = shiftDay?.date === dateStr ? shiftDay : undefined;
  const roomShifts = shiftResult?.shifts.filter((shift) => shift.roomCode === room) ?? [];

  const waiting = useMemo(() => {
    const w: Record<string, number> = {};
    obgynRows
      .filter((a) => a.status === 'CHECKED_IN')
      .forEach((a) => {
        w[a.roomCode] = (w[a.roomCode] ?? 0) + 1;
      });
    return w;
  }, [obgynRows]);

  const roomOptions = useMemo(() => {
    const list = catalog?.rooms ?? [];
    return [
      {
        value: 'ALL',
        label: 'Tất cả phòng',
        detail: '',
      },
      ...list.map((r) => {
        const waitCount = waiting[r.code] ?? 0;
        return {
          value: r.code,
          label: r.code,
          detail: [r.name, waitCount > 0 ? `${waitCount} ca chờ` : ''].filter(Boolean).join(' · '),
        };
      }),
    ];
  }, [catalog, waiting]);

  useEffect(() => {
    if (
      catalog?.rooms?.length &&
      !catalog.rooms.some((r) => r.code === room) &&
      room !== 'ALL'
    ) {
      setRoom('ALL');
    }
  }, [catalog, room]);

  const changeDate = (nextDate: typeof date) => {
    setDoctorId(undefined);
    setDate(nextDate);
  };
  const selectDoctor = (nextDoctor?: string) => {
    setDoctorId(nextDoctor);
    setStatus(undefined);
  };
  const refreshSchedule = () => {
    setReload((value) => value + 1);
    setShiftReload((value) => value + 1);
    setNow(Date.now());
  };

  const allPatients = useMemo(
    () => ({ ...patients, ...(search?.patients ?? {}) }),
    [patients, search],
  );

  const [openAppointment, setOpenAppointment] =
    useState<DeskAppointment | null>(null);

  const handleOpenAppointment = (a: DeskAppointment) => {
    setOpenAppointment(a);
    setOpenId(a.id);
  };

  const opened = useMemo(
    () =>
      [...rows, ...(search?.appointments ?? [])].find(
        (a) => a.id === openId || a.code === openId,
      ) ?? openAppointment,
    [rows, search, openId, openAppointment],
  );

  const replace = (n: DeskAppointment) => {
    setRows((cur) => cur.map((a) => (a.id === n.id ? n : a)));
    setSearch((cur) =>
      cur
        ? {
            ...cur,
            appointments: cur.appointments.map((a) => (a.id === n.id ? n : a)),
          }
        : cur,
    );
  };

  useEffect(() => {
    if (!catalog || !vnpayReturnContext) return;
    let live = true;
    const refreshReturnedInvoice = async () => {
      try {
        let latest = vnpayReturnContext.appointment;
        for (let attempt = 0; attempt < 5; attempt += 1) {
          latest = await refreshAppointment(request, catalog, latest);
          if (!live) return;
          replace(latest);
          const settledInvoice =
            latest.invoices?.find(
              (invoice) => invoice.id === vnpayReturnContext.invoiceId,
            ) ?? latest.invoice;
          if (settledInvoice && settledInvoice.balance <= 0) {
            if (
              vnpayReturnContext.completeCheckInAfterPayment &&
              latest.status === 'BOOKED'
            ) {
              const checkIn = await checkInAppointment(request, latest);
              latest = await refreshAppointment(request, catalog, latest);
              if (!live) return;
              replace(latest);
              if (latest.queueCode) setVnpayPrintAppointment(latest);
              message.success(
                `VNPay đã xác nhận thanh toán; check-in hoàn tất${checkIn.ticketCode ? `, số thứ tự ${checkIn.ticketCode}` : ''}.`,
              );
            } else {
              if (latest.queueCode) setVnpayPrintAppointment(latest);
              message.success(
                'VNPay đã xác nhận thanh toán. Hóa đơn đã được cập nhật.',
              );
            }
            return;
          }
          if (attempt < 4)
            await new Promise((resolve) => window.setTimeout(resolve, 2000));
        }
        if (
          vnpayReturnContext.responseCode &&
          vnpayReturnContext.responseCode !== '00'
        ) {
          message.warning(
            'VNPay trả về giao dịch chưa thành công. Hóa đơn vẫn chưa được ghi nhận đã thanh toán.',
          );
        } else {
          message.info(
            'Đã quay lại đúng hồ sơ. Hệ thống đang chờ VNPay xác nhận hóa đơn; bạn có thể làm mới để kiểm tra lại.',
          );
        }
      } catch (error) {
        if (live)
          message.error(
            `Không thể làm mới hóa đơn sau khi quay lại: ${errText(error)}`,
          );
      }
    };
    void refreshReturnedInvoice();
    return () => {
      live = false;
    };
  }, [catalog, message, request, vnpayReturnContext]);

  const run = async (a: DeskAppointment, fn: () => Promise<void>) => {
    setBusy(true);
    try {
      await fn();
      if (catalog) replace(await refreshAppointment(request, catalog, a));
    } catch (e) {
      const detail = errText(e);
      if (
        detail.includes('Case đã có người nhận hoặc đang xử lý') ||
        detail.includes(
          'Case đã có người xử lý hoặc đang thực hiện thao tác khác',
        )
      )
        modal.warning({ title: 'Không thể thao tác', content: detail });
      else message.error(detail);
    } finally {
      setBusy(false);
    }
  };

  const checkIn = (a: DeskAppointment) =>
    run(a, async () => {
      await openReceptionCase(request, {
        appointmentId: a.id,
        patientId: a.patientId,
        arrivalAt: new Date().toISOString(),
      });
      message.success(
        'Đã ghi nhận bệnh nhân đến. Mở case ở chuông công việc để tiếp tục.',
      );
    });

  const cancel = (a: DeskAppointment) =>
    run(a, async () => {
      await cancelAppointment(
        request,
        a,
        'Lễ tân hủy lịch theo yêu cầu bệnh nhân',
      );
      message.success('Đã hủy lịch hẹn');
    });

  const requestReassignment = async (a: DeskAppointment, reason: string) => {
    setBusy(true);
    try {
      await request(
        `/api/appointment/appointments/${encodeURIComponent(a.id)}/reassignment-required`,
        {
          method: 'POST',
          body: JSON.stringify({ reason, expectedVersion: a.version }),
        },
      );
      if (catalog) replace(await refreshAppointment(request, catalog, a));
      message.success('Đã đưa lịch vào danh sách cần phân công lại.');
    } catch (e) {
      const detail = errText(e);
      if (
        detail.includes(
          'Case đã có người xử lý hoặc đang thực hiện thao tác khác',
        )
      )
        modal.warning({ title: 'Không thể thay đổi lịch', content: detail });
      else message.error(detail);
      throw e;
    } finally {
      setBusy(false);
    }
  };

  const collect = (
    a: DeskAppointment,
    invoice: DeskInvoice | undefined = a.invoice ?? undefined,
  ) =>
    run(a, async () => {
      if (!invoice) return;
      await collectCash(request, invoice);
      message.success('Đã thu tiền thành công');
    });

  const payVnpay = async (a: DeskAppointment, invoice: DeskInvoice) => {
    setBusy(true);
    try {
      const returnPath = `${window.location.pathname}${window.location.search}${window.location.hash}`;
      const attempt = await createReceptionVnpayAttempt(
        request,
        invoice,
        returnPath,
      );
      const context: VnpayReturnContext = {
        txnRef: attempt.txnRef,
        returnPath,
        invoiceId: invoice.id,
        appointment: a,
        patient: allPatients[a.patientId],
        page: { room, date: dateStr, status, source, query: trimmed },
      };
      window.sessionStorage.setItem(
        PENDING_VNPAY_RETURN_KEY,
        JSON.stringify(context),
      );
      window.location.assign(attempt.paymentUrl);
    } catch (error) {
      const detail = errText(error);
      if (
        detail.includes(
          'Case đã có người xử lý hoặc đang thực hiện thao tác khác',
        )
      )
        modal.warning({ title: 'Không thể xử lý thanh toán', content: detail });
      else message.error(detail);
      setBusy(false);
    }
  };

  const handleCreateWalkIn = async (data: WalkInInput) => {
    try {
      const res = await createWalkInAppointment(request, data);
      if (res.receptionWarning)
        message.warning(
          `${res.receptionWarning} Mã lịch: ${res.appointmentCode || res.code || ''}`,
        );
      else
        message.success(
          `Đã ghi nhận bệnh nhân vãng lai. Mở case ở chuông công việc để tiếp tục. Mã lịch: ${res.appointmentCode || res.code || ''}`,
        );
      setWalkInOpen(false);
      setReload((n) => n + 1);
    } catch (err: any) {
      message.error(errText(err));
      throw err;
    }
  };

  const handleOpenPatientDetail = async (a: DeskAppointment) => {
    if (!catalog) return;
    setSearching(true);
    setTargetAppointmentId(a.id);
    try {
      const res = await loadPatientWorkspace(request, catalog, a.patientId);
      const existing = res.appointments ?? [];
      const hasClicked = existing.some(
        (item) => item.id === a.id || item.code === a.code,
      );
      const allAppts = hasClicked ? existing : [a, ...existing];

      const patient = res.found[0] ||
        allPatients[a.patientId] || {
          id: a.patientId,
          fullName: 'Bệnh nhân',
          emergencyContacts: [],
        };

      const finalRes = {
        found: [patient],
        patients: { [patient.id]: patient, ...res.patients },
        appointments: allAppts,
      };

      skipSearchRef.current = true;
      setSearch(finalRes);
      setQuery(patient.phone || patient.fullName);
    } catch (err) {
      console.error('Lỗi khi mở hồ sơ bệnh nhân:', err);
      const p = allPatients[a.patientId] || {
        id: a.patientId,
        fullName: 'Bệnh nhân',
        emergencyContacts: [],
      };
      const patientApps = rows.filter((item) => item.patientId === a.patientId);
      const hasClicked = patientApps.some((item) => item.id === a.id);
      const allAppts = hasClicked ? patientApps : [a, ...patientApps];

      skipSearchRef.current = true;
      setSearch({
        found: [p],
        patients: { [p.id]: p },
        appointments: allAppts,
      });
      setQuery(p.phone || p.fullName);
    } finally {
      setSearching(false);
    }
  };

  const clear = useCallback(() => {
    caseSelectionSequence.current++;
    setWorkCase(null);
    setQuery('');
    setTargetAppointmentId(null);
    setSearch(null);
    setResetSignal((n) => n + 1);
  }, []);

  const openWorkCase = async (item: ReceptionWorkItem) => {
    const sequence = ++caseSelectionSequence.current;
    setWorkCase(item);
    setSearch(null);
    setTargetAppointmentId(item.appointmentId);
    setQuery('');
    if (!catalog) {
      message.error('Chưa tải được dữ liệu tiếp đón. Vui lòng thử lại.');
      return;
    }
    setSearching(true);
    try {
      const result = await loadPatientWorkspace(request, catalog, item.patientId);
      if (sequence !== caseSelectionSequence.current) return;
      if (!result.found.length) throw new Error('Không tìm thấy hồ sơ bệnh nhân của case.');
      skipSearchRef.current = true;
      setSearch(result);
      setQuery(result.found[0].phone || result.found[0].fullName);
      if (!item.appointmentId || !result.appointments.some(a => a.id === item.appointmentId)) {
        message.warning('Không tìm thấy lịch liên kết. Hãy kiểm tra hồ sơ bệnh nhân trước khi tiếp tục.');
      }
    } catch (err) {
      if (sequence === caseSelectionSequence.current) message.error(errText(err));
    } finally {
      if (sequence === caseSelectionSequence.current) setSearching(false);
    }
  };

  return (
    <div className="reception-desk">
      <header className="reception-desk-header">
        <div className="reception-desk-container reception-desk-header-inner">
          <PortalBrand />

          <div className="reception-desk-header-actions">
            <div className="reception-desk-header-search">
              <PatientSearchBar
                onSearch={value => { caseSelectionSequence.current++; setWorkCase(null); setQuery(value); }}
                resetSignal={resetSignal}
                value={query}
              />
            </div>
            <Button
              type="primary"
              icon={<UserAddOutlined />}
              onClick={() => { setWalkInContext(undefined); setWalkInOpen(true); }}
              className="reception-desk-walk-in"
            >
              + Tiếp nhận vãng lai
            </Button>
            <ReceptionWorkBell onOpenCase={item => void openWorkCase(item)} />
            <UserChip
              displayName={userName}
              avatarUrl={avatarPreview}
              showWorkspaceLink={false}
              onLogout={handleLogout}
            />
          </div>
        </div>
      </header>

      <main className="reception-desk-container reception-desk-content">
        {error && (
          <Alert
            type="error"
            showIcon
            message="Không tải được dữ liệu"
            description={error}
            action={
              <Button size="small" onClick={() => setReload((n) => n + 1)}>
                Thử lại
              </Button>
            }
          />
        )}

        {trimmed.length >= 2 ? (
          searching || !search ? (
            <Skeleton active paragraph={{ rows: 6 }} />
          ) : (
            <SearchResults
              query={trimmed}
              patients={search.found}
              patientMap={allPatients}
              appointments={search.appointments}
              catalog={catalog}
              busy={busy}
              targetAppointmentId={targetAppointmentId}
              workCase={workCase}
              onWorkUpdated={replace}
              autoPrintAppointment={vnpayPrintAppointment}
              onOpen={handleOpenAppointment}
              onCheckIn={checkIn}
              onCancel={cancel}
              onCollect={collect}
              onPrint={(w) => message.info(`Đang gửi lệnh in ${w}...`)}
              onClear={clear}
              onPatientUpdated={(updated) => {
                message.success('Đã cập nhật thông tin bệnh nhân thành công!');
                setPatients((prev) => ({ ...prev, [updated.id]: updated }));
                setSearch((prev) =>
                  prev
                    ? {
                        ...prev,
                        found: prev.found.map((p) =>
                          p.id === updated.id ? updated : p,
                        ),
                        patients: { ...prev.patients, [updated.id]: updated },
                      }
                    : prev,
                );
              }}
              onAppointmentUpdated={(updated) => {
                message.success('Đã dời lịch khám thành công!');
                replace(updated);
                setReload((n) => n + 1);
              }}
            />
          )
        ) : (
          <section className="reception-schedule" aria-label="Lịch hẹn theo phòng">
            <div className="reception-schedule-filters" role="group" aria-label="Bộ lọc lịch hẹn">
              <div className="reception-schedule-field reception-schedule-room">
                <label htmlFor="reception-schedule-room">Phòng khám</label>
                <Select
                  id="reception-schedule-room"
                  value={room}
                  onChange={(value) => { setDoctorId(undefined); setRoom(value); }}
                  showSearch={{ optionFilterProp: ['label', 'detail'] }}
                  options={roomOptions}
                  optionRender={({ data }) => (
                    <div className="reception-schedule-room-option">
                      <strong>{data.label}</strong>
                      {data.detail && <span>{data.detail}</span>}
                    </div>
                  )}
                />
              </div>

              <div className="reception-schedule-field">
                <label htmlFor="reception-schedule-date">Ngày khám</label>
                <div className="reception-schedule-date-control">
                  <Button aria-label="Ngày trước" icon={<LeftOutlined />} onClick={() => changeDate(date.subtract(1, 'day'))} />
                  <DatePicker
                    id="reception-schedule-date"
                    value={date}
                    allowClear={false}
                    format={[
                      (value) => value.format('YYYY-MM-DD') === today ? `Hôm nay, ${value.format('DD/MM')}` : value.format('DD/MM/YYYY'),
                      'DD/MM/YYYY',
                    ]}
                    onChange={(value) => value && changeDate(value)}
                  />
                  <Button aria-label="Ngày sau" icon={<RightOutlined />} onClick={() => changeDate(date.add(1, 'day'))} />
                </div>
              </div>

              <div className="reception-schedule-field">
                <label htmlFor="reception-schedule-source">Nguồn</label>
                <Select
                  id="reception-schedule-source"
                  allowClear
                  placeholder="Tất cả"
                  value={source}
                  onChange={setSource}
                  options={Object.entries(sourceMeta).map(([value, m]) => ({ value, label: m.label }))}
                />
              </div>

              <Button
                icon={<ReloadOutlined />}
                onClick={refreshSchedule}
              >
                Làm mới
              </Button>
            </div>
            {!allRooms && (
              <RoomDoctorSchedule
                title={dateStr === today ? `Bác sĩ hôm nay tại ${room}` : `Lịch bác sĩ tại ${room} ngày ${date.format('DD/MM/YYYY')}`}
                shifts={roomShifts}
                appointments={loadedDate === dateStr ? sourceRows : null}
                selectedDoctorId={doctorId}
                onSelectDoctor={selectDoctor}
                now={now}
                loading={!shiftResult}
                failed={shiftResult?.failed ?? false}
              />
            )}
            <StatsStrip data={doctorRows} status={status} onSelect={setStatus} />
            <div className="reception-schedule-table">
              {!error && (loadedDate !== dateStr || loading && !rows.length) ? (
                <Skeleton active paragraph={{ rows: 6 }} />
              ) : (
                <AppointmentTable
                  data={tableData}
                  patients={allPatients}
                  loading={loading}
                  hideRoom={!allRooms}
                  emptyText={error ? 'Chưa tải được danh sách lịch hẹn.' : (
                    <div className="reception-schedule-empty">
                      <span>
                        {allRooms ? 'Chưa có lịch hẹn' : `${room} chưa có lịch hẹn`} ngày {date.format('DD/MM/YYYY')}
                        {doctorId || status || source ? ' theo bộ lọc đang chọn.' : '.'}
                      </span>
                      {!loading && catalog && !doctorId && !status && !source && dateStr >= today && (
                        <Button
                          type="primary"
                          onClick={() => {
                            setWalkInContext({ date: dateStr, room: allRooms ? undefined : room });
                            setWalkInOpen(true);
                          }}
                        >
                          Tạo lịch hẹn
                        </Button>
                      )}
                    </div>
                  )}
                  onOpen={handleOpenPatientDetail}
                  onOpenPatient={handleOpenPatientDetail}
                  onCheckIn={checkIn}
                />
              )}
            </div>
          </section>
        )}
      </main>

      <WalkInModal
        open={walkInOpen}
        catalog={catalog}
        request={request}
        initialPatient={search?.found?.[0] || null}
        initialContext={walkInContext}
        onCancel={() => setWalkInOpen(false)}
        onSubmit={handleCreateWalkIn}
        onPatientUpdated={(updated) => {
          message.success('Đã cập nhật thông tin bệnh nhân thành công!');
          setPatients((prev) => ({ ...prev, [updated.id]: updated }));
          setSearch((prev) =>
            prev
              ? {
                  ...prev,
                  found: prev.found.map((p) =>
                    p.id === updated.id ? updated : p,
                  ),
                  patients: { ...prev.patients, [updated.id]: updated },
                }
              : prev,
          );
        }}
      />

      <AppointmentDrawer
        appointment={opened}
        patient={opened ? allPatients[opened.patientId] : undefined}
        busy={busy}
        onClose={() => {
          setOpenId(null);
          setOpenAppointment(null);
        }}
        onCheckIn={checkIn}
        onCancel={cancel}
        onRequestReassignment={requestReassignment}
        onCollect={collect}
        onPayVnpay={payVnpay}
        onPrint={(w) => message.info(`Đang gửi lệnh in ${w}...`)}
      />
    </div>
  );
}

/** Màn hình lễ tân: một trang duy nhất (tìm kiếm → lịch hẹn theo phòng → drawer chi tiết). */
export function ReceptionistWorkspacePage() {
  return (
    <ConfigProvider
      locale={viVN}
      theme={{
        token: {
          colorPrimary: '#0B5CAD',
          borderRadius: 10,
          borderRadiusLG: 12,
          colorBgLayout: '#F0F6FD',
        },
      }}
    >
      <AntApp>
        <Desk />
      </AntApp>
    </ConfigProvider>
  );
}
