// File: frontend/lib/providers/profile_draft_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:khetconnect/models/profile_draft.dart';

class ProfileDraftNotifier extends Notifier<ProfileDraft> {
  @override
  ProfileDraft build() => const ProfileDraft();

  void setName(String v) => state = state.copyWith(name: v);
  void setRole(String v) => state = state.copyWith(role: v);
  void setVillage(String v) => state = state.copyWith(village: v);
  void setDistrict(String v) => state = state.copyWith(district: v);
}

final profileDraftProvider =
NotifierProvider<ProfileDraftNotifier, ProfileDraft>(
  ProfileDraftNotifier.new,
);