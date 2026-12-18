import 'dart:async';

import '../../../core/errors/api_exception.dart';
import '../../../core/viewmodels/view_model.dart';
import '../../../core/utils/request_id.dart';
import '../models/appointment.dart';
import '../models/booking.dart';
import '../repositories/booking_repository.dart';

class BookingViewModel extends ViewModel {
  BookingViewModel(this.repository, {DateTime Function()? now})
    : now = now ?? DateTime.now;
  final BookingRepository repository;
  final DateTime Function() now;
  List<BookingService> services = [];
  List<BookingSpecialty> specialties = [];
  List<BookingDoctor> doctors = [];
  List<BookingSlot> slots = [];
  BookingService? service;
  bool pretermResearchConsent = false;
  BookingDoctor? doctor;
  BookingSlot? slot;
  BookingQuote? quote;
  BookingMode mode = BookingMode.rank;
  Appointment? created;
  int step = 1;
  String date = '';
  bool loading = false;
  bool doctorsLoading = false;
  bool slotsLoading = false;
  bool quoteLoading = false;
  bool busy = false;
  String? error;
  String? slotsError;
  String? quoteError;
  String? cleanupError;
  DateTime? _selectionExpiresAt;
  BookingHold? _hold;
  String? _holdKey;
  String? _bookKey;
  String? _confirmedNotes;
  bool _bookingAttempted = false;
  bool get awaitingResult => _holdKey != null && created == null;
  bool get canChange => !busy && !awaitingResult;
  int _slotsRequest = 0;
  int _quoteRequest = 0;
  int _doctorsRequest = 0;
  Timer? _ticker;
  bool _active = false;
  int get remainingSeconds => _selectionExpiresAt == null
      ? 0
      : _selectionExpiresAt!.difference(now()).inSeconds.clamp(0, 300);
  bool get expired => slot != null && remainingSeconds <= 0;
  bool get canConfirm =>
      step == 3 &&
      slot != null &&
      quote != null &&
      !quoteLoading &&
      !busy &&
      (!expired || awaitingResult);
  List<DateTime> get dates {
    final clinicNow = now().toUtc().add(const Duration(hours: 7));
    final today = DateTime.utc(clinicNow.year, clinicNow.month, clinicNow.day);
    return List.generate(14, (index) => today.add(Duration(days: index + 1)));
  }

  Future<void> initialize() async {
    if (loading) return;
    final captured = revision;
    loading = true;
    error = null;
    emit();
    try {
      final result = await Future.wait([
        repository.services(),
        repository.specialties(),
      ]);
      if (!current(captured)) return;
      specialties = (result[1] as List<BookingSpecialty>)
          .where((item) => item.active)
          .toList();
      services = (result[0] as List<BookingService>)
          .where(
            (item) =>
                item.enabled &&
                specialties.any(
                  (specialty) => specialty.id == item.specialtyId,
                ),
          )
          .toList();
    } catch (exception) {
      if (current(captured)) error = errorMessage(exception);
    } finally {
      if (current(captured)) {
        loading = false;
        emit();
      }
    }
  }

  void setActive(bool active) {
    _active = active;
    _ticker?.cancel();
    if (active && slot != null && created == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!disposed) emit();
        if (expired) _ticker?.cancel();
      });
    }
  }

  void selectService(BookingService value) {
    if (!canChange) return;
    _clearSelection();
    service = value;
    pretermResearchConsent = false;
    doctor = null;
    doctors = [];
    _doctorsRequest++;
    doctorsLoading = false;
    mode = BookingMode.rank;
    date = bookingDate(dates.first);
    quote = null;
    step = 1;
    error = null;
    emit();
  }

  void setPretermResearchConsent(bool value) {
    if (!canChange || service?.pretermPredictionEnabled != true) return;
    pretermResearchConsent = value;
    emit();
  }

  Future<void> next() async {
    if (!canChange) return;
    if (step == 1) {
      if (service == null) {
        error = 'Vui lòng chọn một dịch vụ để tiếp tục.';
        emit();
        return;
      }
      step = 2;
      emit();
      await Future.wait([_loadDoctors(), loadSlots()]);
    } else if (step == 2) {
      if (slot == null || expired) {
        error = 'Vui lòng chọn khung giờ còn trống và còn thời gian xác nhận.';
        emit();
        return;
      }
      if (quoteLoading || quote == null) {
        error = 'Vui lòng tải lại chi phí dự kiến trước khi tiếp tục.';
        emit();
        return;
      }
      error = null;
      step = 3;
      emit();
    }
  }

  void back() {
    if (!canChange || step <= 1 || step >= 4) return;
    step--;
    error = null;
    emit();
  }

  Future<void> _loadDoctors() async {
    final selected = service;
    if (selected?.specialtyId == null) return;
    final captured = revision;
    final request = ++_doctorsRequest;
    doctorsLoading = true;
    emit();
    try {
      final result = await repository.doctors(selected!.specialtyId!);
      if (current(captured) &&
          request == _doctorsRequest &&
          service?.id == selected.id) {
        doctors = result
            .where(
              (item) =>
                  item.active &&
                  item.specialtyIds.contains(selected.specialtyId),
            )
            .toList();
      }
    } catch (exception) {
      if (current(captured) && request == _doctorsRequest) {
        error = errorMessage(exception);
      }
    } finally {
      if (current(captured) && request == _doctorsRequest) {
        doctorsLoading = false;
        emit();
      }
    }
  }

  Future<void> selectMode(BookingMode value) async {
    if (!canChange || mode == value) return;
    _clearSelection();
    mode = value;
    doctor = null;
    quote = null;
    emit();
    await loadSlots();
  }

  Future<void> selectDoctor(BookingDoctor value) async {
    if (!canChange) return;
    _clearSelection();
    doctor = value;
    quote = null;
    emit();
    await loadSlots();
  }

  Future<void> selectDate(String value) async {
    if (!canChange || date == value) return;
    _clearSelection();
    date = value;
    quote = null;
    emit();
    await loadSlots();
  }

  Future<void> loadSlots({bool background = false}) async {
    if (disposed ||
        busy ||
        service == null ||
        (background && (step != 2 || slotsLoading))) {
      return;
    }
    final captured = revision;
    final request = ++_slotsRequest;
    if (mode == BookingMode.doctor && doctor == null) {
      slots = [];
      slotsError = null;
      emit();
      return;
    }
    slotsLoading = true;
    if (!background) {
      slots = [];
      slotsError = null;
    }
    emit();
    try {
      final result = await repository.slots(
        serviceId: service!.id,
        mode: mode,
        date: date,
        doctorId: doctor?.id,
      );
      if (!current(captured) || request != _slotsRequest) return;
      slots = result;
      slotsError = null;
      if (slot != null &&
          !slots.any((item) => item.key == slot!.key && item.available)) {
        _clearSelection(invalidateSlots: false);
        error = 'Khung giờ vừa chọn không còn trống. Vui lòng chọn lại.';
      }
    } catch (exception) {
      if (current(captured) && request == _slotsRequest) {
        slotsError = errorMessage(exception);
      }
    } finally {
      if (current(captured) && request == _slotsRequest) {
        slotsLoading = false;
        emit();
      }
    }
    if (current(captured) && request == _slotsRequest && !background) {
      await loadQuote();
    }
  }

  Future<void> selectSlot(BookingSlot value) async {
    if (!canChange || !value.available || slotsLoading) return;
    _clearSelection();
    slot = value;
    _selectionExpiresAt = now().add(const Duration(minutes: 5));
    setActive(_active);
    error = null;
    emit();
    await loadQuote();
  }

  Future<void> loadQuote({bool refresh = false}) async {
    final chosen = service;
    if (chosen == null || (mode == BookingMode.doctor && doctor == null)) {
      return;
    }
    final request = ++_quoteRequest;
    quoteError = null;
    if (refresh) {
      quoteLoading = true;
      emit();
      try {
        final rows = await repository.services();
        if (disposed || request != _quoteRequest) return;
        final updated = rows
            .where((s) => s.id == chosen.id && s.enabled)
            .firstOrNull;
        if (updated == null) {
          throw const ApiException('Dịch vụ không còn mở đặt lịch.');
        }
        service = updated;
      } catch (e) {
        if (disposed || request != _quoteRequest) return;
        quote = null;
        quoteError = errorMessage(e);
        quoteLoading = false;
        emit();
        return;
      }
    }
    quote = BookingQuote.forSelection(service!, mode, doctor);
    quoteLoading = false;
    if (quote == null) quoteError = 'Chưa có giá cho lựa chọn này. Vui lòng tải lại hoặc chọn dịch vụ khác.';
    emit();
  }

  Future<bool> confirm(String notes, {required bool profileComplete}) async {
    if (!canConfirm || created != null) return false;
    if (!profileComplete && !awaitingResult) {
      error = 'Vui lòng hoàn thiện hồ sơ người khám trước khi xác nhận.';
      emit();
      return false;
    }
    if (notes.trim().length > 2000) {
      error = 'Lý do khám tối đa 2000 ký tự.';
      emit();
      return false;
    }
    final captured = revision;
    busy = true;
    error = null;
    _holdKey ??= newRequestId();
    _bookKey ??= newRequestId();
    _confirmedNotes ??= notes.trim();
    emit();
    try {
      _hold ??= await repository.hold(
        serviceId: service!.id,
        mode: mode,
        slot: slot!,
        key: _holdKey!,
        doctorId: doctor?.id,
      );
      if (!current(captured)) return false;
      if (!_bookingAttempted && !_hold!.expiresAt.isAfter(now())) {
        throw const ApiException(
          'Khung giờ đã hết thời gian giữ chỗ.',
          status: 409,
          code: 'HOLD_EXPIRED',
        );
      }
      _bookingAttempted = true;
      final result = await repository.book(
        _hold!.id,
        _confirmedNotes!,
        _bookKey!,
        pretermResearchConsent: pretermResearchConsent,
      );
      if (!current(captured)) return false;
      created = result;
      step = 4;
      _ticker?.cancel();
      return true;
    } catch (exception) {
      if (!current(captured)) return false;
      final unavailable =
          exception is ApiException &&
          [
            'SLOT_NOT_AVAILABLE',
            'HOLD_EXPIRED',
            'HOLD_NOT_ACTIVE',
          ].contains(exception.code);
      if (unavailable) {
        _bookingAttempted = false;
        _clearSelection();
        step = 2;
        error = 'Khung giờ vừa chọn không còn khả dụng. Vui lòng chọn lại giờ trống.';
      } else if (exception is ApiException &&
          [400, 403, 404, 422].contains(exception.status)) {
        _bookingAttempted = false;
        final hold = _hold;
        if (hold != null) await _release(hold.id);
        if (!current(captured)) return false;
        _hold = null;
        _holdKey = null;
        _bookKey = null;
        _confirmedNotes = null;
        error = exception.code == 'PATIENT_NOT_ELIGIBLE'
            ? 'Hồ sơ chưa đủ điều kiện đặt lịch. Vui lòng kiểm tra thông tin hoặc liên hệ bệnh viện.'
            : errorMessage(exception);
      } else {
        error = awaitingResult
            ? 'Chưa nhận được kết quả xác nhận. Vui lòng thử lại để kiểm tra kết quả đặt lịch.'
            : errorMessage(exception);
      }
      return false;
    } finally {
      if (current(captured)) {
        busy = false;
        emit();
      }
    }
  }

  void _clearSelection({bool invalidateSlots = true}) {
    if (invalidateSlots) _slotsRequest++;
    _quoteRequest++;
    quoteError = null;
    _ticker?.cancel();
    slotsLoading = false;
    quoteLoading = false;
    final hold = _hold;
    if (hold != null && !_bookingAttempted) unawaited(_release(hold.id));
    slot = null;
    _selectionExpiresAt = null;
    _hold = null;
    _holdKey = null;
    _bookKey = null;
    _confirmedNotes = null;
    _bookingAttempted = false;
  }

  Future<void> retry() async {
    error = null;
    if (step == 1) {
      await initialize();
    } else {
      await Future.wait([_loadDoctors(), loadSlots()]);
    }
  }

  Future<void> _release(String id) async {
    try {
      await repository.release(id);
    } catch (exception) {
      cleanupError = errorMessage(exception);
    }
  }

  void startOver() {
    if (busy || awaitingResult) return;
    _clearSelection();
    created = null;
    service = null;
    doctor = null;
    quote = null;
    step = 1;
    error = null;
    emit();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    final hold = _hold;
    if (hold != null && !_bookingAttempted) unawaited(_release(hold.id));
    super.dispose();
  }
}
