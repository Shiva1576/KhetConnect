// File: frontend/lib/models/app_user.dart
class AppUser {
  const AppUser({
    required this.id,
    required this.phoneNumber,
    required this.role,
    required this.languagePref,
    required this.trustScore,
    required this.ratingCount,
    required this.profileComplete,
    this.name,
    this.village,
    this.district,
    this.lat,
    this.lng,
  });

  final String id;
  final String phoneNumber;
  final String? name;
  final String role; // farmer | provider | both
  final String? village;
  final String? district;
  final double? lat;
  final double? lng;
  final String languagePref;
  final num trustScore;
  final int ratingCount;

  /// Server flag: name + district + location all set. Location is collected
  /// in Stage 5, so this stays false after Stage 4 profile setup.
  final bool profileComplete;

  /// What THIS app stage collects. Drives the "profile setup" screens.
  bool get needsProfileSetup =>
      (name == null || name!.trim().isEmpty) ||
          (district == null || district!.trim().isEmpty);

  factory AppUser.fromJson(Map<String, dynamic> j) {
    return AppUser(
      id: j['id'] as String,
      phoneNumber: (j['phone_number'] as String?) ?? '',
      name: j['name'] as String?,
      role: (j['role'] as String?) ?? 'farmer',
      village: j['village'] as String?,
      district: j['district'] as String?,
      lat: (j['lat'] as num?)?.toDouble(),
      lng: (j['lng'] as num?)?.toDouble(),
      languagePref: (j['language_pref'] as String?) ?? 'hi',
      // Defensive: a decimal may arrive as a number or as a string.
      trustScore: num.tryParse('${j['trust_score'] ?? 0}') ?? 0,
      ratingCount: (j['rating_count'] as num?)?.toInt() ?? 0,
      profileComplete: (j['profile_complete'] as bool?) ?? false,
    );
  }
}