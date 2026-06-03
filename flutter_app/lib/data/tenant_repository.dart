import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:supabase_flutter/supabase_flutter.dart";

import "../core/supabase/supabase_providers.dart";

class TenantRepository {
  TenantRepository(this._client);

  final SupabaseClient _client;

  User get _user {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError("User is not authenticated.");
    }
    return user;
  }

  Future<List<Map<String, dynamic>>> loadMemberships() async {
    return _client
        .from("unit_memberships")
        .select("unit_id, units(unit_label, properties(name))")
        .eq("tenant_user_id", _user.id)
        .eq("active", true)
        .order("created_at", ascending: false);
  }

  Future<List<Map<String, dynamic>>> loadTenantRequests() async {
    return _client
        .from("maintenance_requests")
        .select("id, title, status, urgency, created_at, unit_id")
        .eq("tenant_user_id", _user.id)
        .order("created_at", ascending: false)
        .limit(100);
  }

  Future<String> createRequest({
    required String unitId,
    required String title,
    required String description,
    required String urgency,
    String? category,
    String? roomLocation,
    String? entryPreference,
    String? tenantNotes,
  }) async {
    final membership = await _client
        .from("unit_memberships")
        .select("unit_id, units(property_id)")
        .eq("tenant_user_id", _user.id)
        .eq("unit_id", unitId)
        .eq("active", true)
        .maybeSingle();

    if (membership == null ||
        membership["units"] == null ||
        membership["units"]["property_id"] == null) {
      throw StateError("Invalid unit selection for this tenant.");
    }

    final inserted = await _client
        .from("maintenance_requests")
        .insert({
          "property_id": membership["units"]["property_id"],
          "unit_id": unitId,
          "tenant_user_id": _user.id,
          "title": title,
          "description": description,
          "urgency": urgency,
          "category": category,
          "room_location": roomLocation,
          "entry_preference": entryPreference,
          "tenant_notes": tenantNotes,
        })
        .select("id")
        .single();

    return inserted["id"] as String;
  }

  Future<void> redeemInviteCode(String code) async {
    final result = await _client.rpc(
      "redeem_unit_invite",
      params: {"invite_code_input": code},
    );

    if (result == null || result is! Map<String, dynamic>) {
      throw StateError("Invite redemption failed.");
    }

    final error = result["error"] as String?;
    if (error != null && error.isNotEmpty) {
      throw StateError(error);
    }
  }
}

final tenantRepositoryProvider = Provider<TenantRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return TenantRepository(client);
});
