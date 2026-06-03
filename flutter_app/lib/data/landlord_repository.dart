import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:supabase_flutter/supabase_flutter.dart";

import "../core/supabase/supabase_providers.dart";

class LandlordRepository {
  LandlordRepository(this._client);

  final SupabaseClient _client;

  User get _user {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError("User is not authenticated.");
    }
    return user;
  }

  Future<List<String>> _ownedPropertyIds() async {
    final rows = await _client
        .from("properties")
        .select("id")
        .eq("landlord_user_id", _user.id)
        .order("created_at", ascending: false);

    return rows.map<String>((row) => row["id"] as String).toList();
  }

  Future<Map<String, int>> loadDashboardCounts() async {
    final propertyIds = await _ownedPropertyIds();

    final propertiesCount = propertyIds.length;
    final requestsCount = propertyIds.isEmpty
        ? 0
        : (await _client
                  .from("maintenance_requests")
                  .select("id")
                  .inFilter("property_id", propertyIds))
              .length;
    final remindersDueSoonCount = propertyIds.isEmpty
        ? 0
        : (await _client
                  .from("maintenance_reminders")
                  .select("id")
                  .inFilter("property_id", propertyIds)
                  .lte(
                    "due_on",
                    DateTime.now()
                        .add(const Duration(days: 7))
                        .toIso8601String()
                        .substring(0, 10),
                  ))
              .length;
    final quoteCount = propertyIds.isEmpty
        ? 0
        : (await _client
                  .from("quote_packets")
                  .select("id")
                  .eq("landlord_user_id", _user.id))
              .length;

    return {
      "properties": propertiesCount,
      "requests": requestsCount,
      "reminders_due_soon": remindersDueSoonCount,
      "quote_packets": quoteCount,
    };
  }

  Future<List<Map<String, dynamic>>> loadProperties() async {
    return _client
        .from("properties")
        .select("id, name, city, state_region, created_at")
        .eq("landlord_user_id", _user.id)
        .order("created_at", ascending: false);
  }

  Future<void> createProperty({
    required String name,
    required String city,
    required String stateRegion,
  }) async {
    await _client.from("properties").insert({
      "landlord_user_id": _user.id,
      "name": name,
      "city": city,
      "state_region": stateRegion,
    });
  }

  Future<List<Map<String, dynamic>>> loadRequests() async {
    final propertyIds = await _ownedPropertyIds();
    if (propertyIds.isEmpty) {
      return [];
    }

    return _client
        .from("maintenance_requests")
        .select("id, title, status, urgency, created_at, unit_id")
        .inFilter("property_id", propertyIds)
        .order("created_at", ascending: false)
        .limit(100);
  }

  Future<List<Map<String, dynamic>>> loadReminders() async {
    final propertyIds = await _ownedPropertyIds();
    if (propertyIds.isEmpty) {
      return [];
    }

    return _client
        .from("maintenance_reminders")
        .select("id, title, reminder_type, due_on, status")
        .inFilter("property_id", propertyIds)
        .order("due_on", ascending: true)
        .limit(100);
  }

  Future<List<Map<String, dynamic>>> loadAssets() async {
    final propertyIds = await _ownedPropertyIds();
    if (propertyIds.isEmpty) {
      return [];
    }

    final units = await _client
        .from("units")
        .select("id")
        .inFilter("property_id", propertyIds);
    final unitIds = units.map<String>((row) => row["id"] as String).toList();
    if (unitIds.isEmpty) {
      return [];
    }

    return _client
        .from("assets")
        .select(
          "id, name, category, unit_id, warranty_expires_on, expected_end_of_life_on",
        )
        .inFilter("unit_id", unitIds)
        .order("created_at", ascending: false)
        .limit(150);
  }

  Future<List<Map<String, dynamic>>> loadQuotePackets() async {
    return _client
        .from("quote_packets")
        .select(
          "id, maintenance_request_id, contractor_name, status, created_at",
        )
        .eq("landlord_user_id", _user.id)
        .order("created_at", ascending: false)
        .limit(100);
  }
}

final landlordRepositoryProvider = Provider<LandlordRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return LandlordRepository(client);
});
