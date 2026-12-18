import 'dart:async';

import '../../features/health/viewmodels/today_schedule.dart';

import '../../api/api_client.dart';
import '../../models.dart';
import '../../core/viewmodels/view_model.dart';
import '../../features/auth/viewmodels/session_view_model.dart';
import '../../features/appointments/viewmodels/appointments_view_model.dart';
import '../../features/profile/viewmodels/profile_view_model.dart';
import '../../features/queue/viewmodels/queue_view_model.dart';
import '../di/app_dependencies.dart';
import '../../features/notifications/viewmodels/notifications_view_model.dart';
import '../../features/notifications/services/push_service.dart';
import '../../features/notifications/repositories/live_updates_repository.dart';
import '../../features/notifications/viewmodels/live_updates_view_model.dart';

enum PatientTab { home, appointments, profile }

/// Application coordinator. Feature state lives in the injected ViewModels.
class AppViewModel extends ViewModel {
  AppViewModel({
    ApiClient? api,
    AppDependencies? dependencies,
    PushGateway? pushGateway,
    InstallationStorage? installationStorage,
    bool? enablePush,
  }) : dependencies = dependencies ?? AppDependencies(api: api) {
    profile = ProfileViewModel(this.dependencies.patients);
    session = SessionViewModel(
      this.dependencies.api,
      this.dependencies.auth,
      profile,
    );
    appointmentsVm = AppointmentsViewModel(this.dependencies.appointments);
    queueVm = QueueViewModel(this.dependencies.queue);
    today = TodaySchedule(this.dependencies.health);
    notificationsVm = NotificationsViewModel(this.dependencies.notifications);
    liveUpdates = LiveUpdatesViewModel(
      LiveUpdatesRepository(this.dependencies.api),
    );
    appointmentEvents = LiveUpdatesViewModel(
      LiveUpdatesRepository(this.dependencies.api, appointments: true),
    )..addListener(liveUpdates.invalidate);
    push = PushViewModel(
      this.dependencies.notifications,
      gateway: pushGateway,
      storage: installationStorage,
      enabled: enablePush,
    );
    this.dependencies.api.onSessionEnding = () async {
      _stopLive();
      today.reset();
      await today.alarms.clear();
      await push.deactivate();
    };
    liveUpdates.addListener(today.invalidate);
    liveUpdates.addListener(appointmentsVm.invalidateHistory);
    push.onInboxChanged = refreshNotifications;
    session.addListener(_sessionChanged);
    for (final vm in [
      profile,
      appointmentsVm,
      queueVm,
      today,
      notificationsVm,
      push,
    ]) {
      vm.addListener(emit);
    }
  }
  final AppDependencies dependencies;
  late final SessionViewModel session;
  late final ProfileViewModel profile;
  late final AppointmentsViewModel appointmentsVm;
  late final QueueViewModel queueVm;
  late final TodaySchedule today;
  late final NotificationsViewModel notificationsVm;
  late final PushViewModel push;
  late final LiveUpdatesViewModel liveUpdates, appointmentEvents;
  void _startLive() {
    liveUpdates.start();
    appointmentEvents.start();
  }

  void _stopLive() {
    appointmentEvents.stop();
    liveUpdates.stop();
  }

  bool _foreground = true;
  bool _dashboardLoaded = false;
  void _sessionChanged() {
    if (session.user == null) {
      _stopLive();
      _dashboardLoaded = false;
      appointmentsVm.reset();
      queueVm.reset();
      today.reset();
      notificationsVm.reset();
    } else if (session.phase == SessionPhase.ready && !_dashboardLoaded) {
      _dashboardLoaded = true;
      unawaited(profile.loadAvatar());
      unawaited(loadAppointments());
      unawaited(loadUpcoming());
      unawaited(refreshQueue());
      unawaited(today.reload(patient!.id));
      unawaited(notificationsVm.load());
      unawaited(push.activate(user!.id));
    }
    if (session.phase == SessionPhase.ready && _foreground) _startLive();
    emit();
  }

  ApiClient get api => dependencies.api;
  SessionPhase get phase => session.phase;
  AuthUser? get user => session.user;
  Patient? get patient => profile.patient;
  bool get busy => session.busy;
  bool get authenticated => user != null;
  String? get sessionError => session.error;
  String? get profileError => session.profileError;
  ({String email, String name})? get registrationDraft =>
      session.registrationDraft;
  set registrationDraft(({String email, String name})? value) =>
      session.registrationDraft = value;
  List<Appointment> get appointments => appointmentsVm.items;
  String? get appointmentStatus => appointmentsVm.status;
  String? get appointmentCursor => appointmentsVm.cursor;
  bool get appointmentsLoading => appointmentsVm.loading;
  bool get loadingMore => appointmentsVm.loadingMore;
  String? get appointmentsError => appointmentsVm.error;
  Appointment? get nextAppointment => appointmentsVm.upcoming;
  bool get upcomingLoading => appointmentsVm.upcomingLoading;
  String? get upcomingError => appointmentsVm.upcomingError;
  QueueJourney? get queue => queueVm.journey;
  bool get queueLoading => queueVm.loading;
  bool get queueLoaded => queueVm.loaded;
  String? get queueError => queueVm.error;
  DateTime? get queueUpdatedAt => queueVm.updatedAt;
  Future<void> initialize() => session.initialize();
  Future<bool> login(String email, String password) =>
      session.login(email, password);
  Future<void> retryProfile() => session.retryProfile();
  Future<void> logout() => session.logout();
  Future<void> saveProfile({
    required String name,
    required String phone,
    required DateTime birthday,
    required String address,
    required String? nationalId,
    required int? expectedVersion,
  }) => session.saveProfile(
    name: name,
    phone: phone,
    birthday: birthday,
    address: address,
    nationalId: nationalId,
    expectedVersion: expectedVersion,
  );
  Future<Patient> reloadPatient() => session.reloadPatient();
  Future<void> selectAppointmentStatus(String? status) =>
      appointmentsVm.selectStatus(status);
  Future<void> loadAppointments({bool more = false}) async {
    if (phase == SessionPhase.ready) await appointmentsVm.load(more: more);
  }

  Future<void> loadUpcoming() async {
    if (phase == SessionPhase.ready) await appointmentsVm.loadUpcoming();
  }

  Future<void> refreshQueue() async {
    if (phase == SessionPhase.ready) await queueVm.refresh();
  }

  void refreshNotifications() {
    if (phase != SessionPhase.ready) return;
    liveUpdates.invalidate();
  }

  void setForeground(bool value) {
    _foreground = value;
    if (value && phase == SessionPhase.ready) {
      _startLive();
      if (patient != null) unawaited(today.reload(patient!.id));
      if (user != null) unawaited(push.activate(user!.id));
    } else {
      _stopLive();
    }
  }

  Future<void> refreshTab(PatientTab tab) async {
    if (disposed || phase != SessionPhase.ready || !_foreground) return;
    await Future.wait<void>([
      notificationsVm.load(background: true),
      if (tab != PatientTab.appointments) profile.refresh(),
      if (tab == PatientTab.home) appointmentsVm.loadUpcoming(background: true),
      if (tab == PatientTab.appointments) appointmentsVm.load(background: true),
      if (tab == PatientTab.home && patient != null)
        today.reload(patient!.id, background: true),
    ]);
  }

  @override
  void dispose() {
    session.removeListener(_sessionChanged);
    api.onSessionEnding = null;
    appointmentEvents.dispose();
    liveUpdates.dispose();
    for (final vm in [
      profile,
      appointmentsVm,
      queueVm,
      today,
      notificationsVm,
      push,
    ]) {
      vm.removeListener(emit);
      vm.dispose();
    }
    session.dispose();
    api.close();
    super.dispose();
  }
}
