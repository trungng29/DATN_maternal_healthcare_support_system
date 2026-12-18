import '../../../core/network/json_response.dart';

Map<String, dynamic> bookingObject(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

class BookingSpecialty {
  BookingSpecialty.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      active = json['status'] == 'ACTIVE';
  final String id;
  final String name;
  final bool active;
}

class BookingService {
  BookingService.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      specialtyId = json['specialtyId'] as String?,
      summary = json['summary'] as String? ?? '',
      durationMinutes = json['durationMinutes'] as int?,
      enabled =
          json['status'] == 'ACTIVE' &&
          json['bookingEnabled'] == true &&
          !['COMING_SOON', 'TEMP_SUSPENDED', 'DISCONTINUED'].contains(
            bookingObject(bookingObject(json['content'])['notice'])['type'],
          ),
      pretermPredictionEnabled = json['pretermPredictionEnabled'] == true,
      baseAmount = _price(json);
  final String id;
  final String name;
  final String? specialtyId;
  final String summary;
  final int? durationMinutes;
  final bool enabled;
  final int? baseAmount;
  final bool pretermPredictionEnabled;
  static int? _price(Map<String, dynamic> json) {
    final value =
        json['price'] ?? bookingObject(json['basePrice'])['amountMinor'];
    if (value is num && value >= 0) return value.toInt();
    final prices = (json['prices'] as List? ?? []).map(jsonObject);
    final amount = prices
        .where(
          (row) =>
              row['status'] == 'ACTIVE' && (row['currency'] ?? 'VND') == 'VND',
        )
        .firstOrNull?['amountMinor'];
    return amount is num && amount >= 0 ? amount.toInt() : null;
  }
}

enum BookingMode {
  rank('RANK'),
  doctor('DOCTOR');

  const BookingMode(this.apiValue);
  final String apiValue;
}

class BookingDoctor {
  BookingDoctor.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = bookingObject(json['profile'])['fullName'] as String,
      title =
          bookingObject(json['profile'])['professionalTitle'] as String? ?? '',
      rank = json['consultationRank'] as String? ?? 'BASIC',
      active = json['status'] == 'ACTIVE',
      specialtyIds = (json['specialties'] as List? ?? [])
          .map((value) => jsonObject(value)['id'] as String)
          .toList();
  final String id;
  final String name;
  final String title;
  final String rank;
  final bool active;
  final List<String> specialtyIds;
}

class BookingSlot {
  BookingSlot.fromJson(Map<String, dynamic> json)
    : startAt = DateTime.parse(json['startAt'] as String),
      endAt = DateTime.parse(json['endAt'] as String),
      mode = json['selectionMode'] == 'DOCTOR'
          ? BookingMode.doctor
          : BookingMode.rank,
      doctorId = json['doctorId'] as String?,
      rank = json['rankCode'] as String?,
      available =
          json['isAvailable'] != false &&
          ((json['availableCapacity'] as num?) ?? 1) > 0;
  final DateTime startAt;
  final DateTime endAt;
  final BookingMode mode;
  final String? doctorId;
  final String? rank;
  final bool available;
  DateTime get clinicStart => startAt.toUtc().add(const Duration(hours: 7));
  DateTime get clinicEnd => endAt.toUtc().add(const Duration(hours: 7));
  String get key =>
      '${startAt.toUtc().toIso8601String()}/${endAt.toUtc().toIso8601String()}/${mode.apiValue}/$doctorId/$rank';
}

class BookingQuote {
  const BookingQuote(this.base, this.surcharge)
    : total = base + surcharge,
      currency = 'VND';

  // Keep in sync with PatientBookingPage.tsx on the web. Only an estimate:
  // holds and appointments are priced by the server, never by this client.
  static const rankFees = {
    'BASIC': 0,
    'SPECIALIST_I': 100000,
    'SPECIALIST_II': 200000,
    'MASTER': 150000,
    'ASSOC_PROFESSOR': 350000,
    'PROFESSOR': 500000,
    'EXPERT': 400000,
    'HEAD_DOCTOR': 250000,
  };
  static BookingQuote? forSelection(
    BookingService service,
    BookingMode mode,
    BookingDoctor? doctor,
  ) {
    final base = service.baseAmount;
    final fee = mode == BookingMode.rank ? 0 : rankFees[doctor?.rank];
    return base == null || fee == null ? null : BookingQuote(base, fee);
  }

  final int base;
  final int surcharge;
  final int total;
  final String currency;
}

class BookingHold {
  BookingHold.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      expiresAt = DateTime.parse(json['expiresAt'] as String);
  final String id;
  final DateTime expiresAt;
}

String bookingDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
