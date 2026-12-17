// File: frontend/lib/models/profile_draft.dart
/// Answers collected across the single-focus profile setup screens.
/// Sent to the backend in ONE PATCH /users/me at the last step.
class ProfileDraft {
  const ProfileDraft({
    this.name = '',
    this.role = 'farmer',
    this.village = '',
    this.district = '',
  });

  final String name;
  final String role; // farmer | provider | both
  final String village;
  final String district;

  ProfileDraft copyWith({
    String? name,
    String? role,
    String? village,
    String? district,
  }) {
    return ProfileDraft(
      name: name ?? this.name,
      role: role ?? this.role,
      village: village ?? this.village,
      district: district ?? this.district,
    );
  }
}