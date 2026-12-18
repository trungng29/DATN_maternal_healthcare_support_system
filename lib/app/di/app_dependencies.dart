import '../../api/api_client.dart';
import '../../features/health/repositories/health_repository.dart';
import '../../api/repositories.dart';
import '../../features/billing/repositories/billing_repository.dart';
import '../../features/notifications/repositories/notification_repository.dart';
import '../../features/appointments/repositories/booking_repository.dart';

/// Constructor injection keeps repositories and the transport replaceable in tests.
class AppDependencies {
  AppDependencies({ApiClient? api})
    : api = api ?? ApiClient(baseUrl: configuredApiBaseUrl()) {
    auth = AuthRepository(this.api);
    patients = PatientRepository(this.api);
    appointments = AppointmentRepository(this.api);
    queue = QueueRepository(this.api);
    billing = BillingRepository(this.api);
    health = HealthRepository(this.api);
    notifications = NotificationRepository(this.api);
    booking = BookingRepository(this.api);
  }
  final ApiClient api;
  late final AuthRepository auth;
  late final PatientRepository patients;
  late final AppointmentRepository appointments;
  late final QueueRepository queue;
  late final BillingRepository billing;
  late final HealthRepository health;
  late final NotificationRepository notifications;
  late final BookingRepository booking;
}
