import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "../../data/landlord_repository.dart";
import "../shared/async_state_view.dart";
import "landlord_scaffold.dart";

final landlordDashboardProvider = FutureProvider<Map<String, int>>((ref) async {
  return ref.watch(landlordRepositoryProvider).loadDashboardCounts();
});

class LandlordDashboardPage extends ConsumerWidget {
  const LandlordDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(landlordDashboardProvider);

    return LandlordScaffold(
      title: "Dashboard",
      child: dataAsync.when(
        data: (counts) {
          final cards = [
            ("Properties", counts["properties"] ?? 0, Icons.home_work_outlined),
            ("Requests", counts["requests"] ?? 0, Icons.build_outlined),
            (
              "Reminders due soon",
              counts["reminders_due_soon"] ?? 0,
              Icons.event_note_outlined,
            ),
            (
              "Quote packets",
              counts["quote_packets"] ?? 0,
              Icons.request_quote_outlined,
            ),
          ];

          return GridView.count(
            crossAxisCount: MediaQuery.of(context).size.width > 900 ? 4 : 2,
            padding: const EdgeInsets.all(16),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: cards
                .map(
                  (item) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(item.$3, size: 34),
                          const SizedBox(height: 10),
                          Text(
                            item.$2.toString(),
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(item.$1, textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          );
        },
        loading: () => const AsyncStateView(),
        error: (error, _) => AsyncStateView(
          message: "Failed to load dashboard: $error",
          onRetry: () => ref.invalidate(landlordDashboardProvider),
        ),
      ),
    );
  }
}
