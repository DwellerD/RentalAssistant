import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:supabase_flutter/supabase_flutter.dart";

import "../core/supabase/supabase_providers.dart";

class ProfileRepository {
  ProfileRepository(this._client);

  final SupabaseClient _client;

  Future<String?> getCurrentRole() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    final result = await _client
        .from("profiles")
        .select("role")
        .eq("id", user.id)
        .maybeSingle();
    return result == null ? null : result["role"] as String?;
  }

  Future<void> upsertProfile({
    required String id,
    required String role,
    required String? fullName,
  }) async {
    await _client.from("profiles").upsert({
      "id": id,
      "role": role,
      "full_name": fullName,
    }, onConflict: "id");
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return ProfileRepository(client);
});

final profileRoleProvider = FutureProvider<String?>((ref) async {
  final repo = ref.watch(profileRepositoryProvider);
  return repo.getCurrentRole();
});
