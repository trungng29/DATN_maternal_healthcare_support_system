class Patient {
  const Patient({
    required this.id,
    required this.name,
    required this.phone,
    required this.dateOfBirth,
    required this.address,
    required this.version,
    required this.profileStatus,
    this.contacts = const [],
    this.nationalId,
    this.nationalIdMasked,
  });
  final String id;
  final List<EmergencyContact> contacts;
  final String name;
  final String phone;
  final DateTime dateOfBirth;
  final String address;
  final String? nationalId;
  final String? nationalIdMasked;
  final int version;
  final String profileStatus;
  factory Patient.fromJson(Map<String, dynamic> json) => Patient(
    id: json['id'] as String,
    name: json['fullName'] as String,
    contacts:
        ((json['emergencyContacts'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(EmergencyContact.fromJson)
            .toList()
          ..sort((a, b) => a.priority.compareTo(b.priority))),
    phone: json['phoneNumber'] as String,
    dateOfBirth: DateTime.parse(json['dateOfBirth'] as String),
    address: json['address'] as String? ?? '',
    nationalId: json['nationalId'] as String?,
    nationalIdMasked: json['nationalIdMasked'] as String?,
    version: json['version'] as int,
    profileStatus: json['profileStatus'] as String,
  );
  String get identityLabel {
    final value = nationalId?.trim();
    return value == null || value.isEmpty ? 'Chưa cập nhật' : value;
  }

  String get initials {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length < 2) return name.isEmpty ? '?' : name[0].toUpperCase();
    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }
}

class EmergencyContact {
  const EmergencyContact(
    this.id,
    this.name,
    this.phone,
    this.relationship,
    this.priority,
  );
  final String id, name, phone, relationship;
  final int priority;
  factory EmergencyContact.fromJson(Map<String, dynamic> json) =>
      EmergencyContact(
        json['id'] as String,
        json['fullName'] as String,
        json['phoneNumber'] as String,
        json['relationship'] as String? ?? '',
        json['priority'] as int? ?? 0,
      );
}

String localPhone(String phone) => phone
    .replaceAll(RegExp(r'\s+'), '')
    .replaceFirst(RegExp(r'^\+84(?=\d{9}$)'), '0');

String displayPhone(String phone) => localPhone(phone).replaceFirstMapped(
  RegExp(r'^(0\d{3})(\d{3})(\d{3})$'),
  (m) => '${m[1]} ${m[2]} ${m[3]}',
);
