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
    final prices = json['prices'] as List? ?? [];
    for (final price in prices) {
      final item = jsonObject(price);
      if (item['status'] == 'ACTIVE') {
        return (item['amountMinor'] as num).toInt();
      }
    }
    return null;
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
  BookingQuote.fromJson(Map<String, dynamic> json)
    : base = (jsonObject(json['basePrice'])['amountMinor'] as num).toInt(),
      surcharge =
          (bookingObject(json['doctorRankSurcharge'])['amountMinor'] as num?)
              ?.toInt() ??
          0,
      total = (jsonObject(json['estimatedTotal'])['amountMinor'] as num)
          .toInt(),
      currency = jsonObject(json['estimatedTotal'])['currency'] as String;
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
