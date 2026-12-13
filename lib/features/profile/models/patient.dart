class Patient {
  const Patient({
    required this.id,
    required this.name,
    required this.phone,
    required this.dateOfBirth,
    required this.address,
    required this.version,
    required this.profileStatus,
    this.nationalId,
    this.nationalIdMasked,
  });
  final String id;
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
    phone: json['phoneNumber'] as String,
    dateOfBirth: DateTime.parse(json['dateOfBirth'] as String),
    address: json['address'] as String? ?? '',
    nationalId: json['nationalId'] as String?,
    nationalIdMasked: json['nationalIdMasked'] as String?,
    version: json['version'] as int,
    profileStatus: json['profileStatus'] as String,
  );
  String get initials {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length < 2) return name.isEmpty ? '?' : name[0].toUpperCase();
    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }
}
