import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "../../data/landlord_repository.dart";
import "../shared/async_state_view.dart";
import "landlord_scaffold.dart";

final landlordRequestsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return ref.watch(landlordRepositoryProvider).loadRequests();
});

class LandlordRequestsPage extends ConsumerWidget {
  const LandlordRequestsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(landlordRequestsProvider);

    return LandlordScaffold(
      title: "Maintenance Requests",
      child: requestsAsync.when(
        data: (requests) => ListView.builder(
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final request = requests[index];
            return ListTile(
              leading: const Icon(Icons.build_outlined),
              title: Text((request["title"] ?? "Request") as String),
              subtitle: Text(
                "Status: ${request["status"]} | Urgency: ${request["urgency"]}",
              ),
            );
          },
        ),
        loading: () => const AsyncStateView(),
        error: (error, _) => AsyncStateView(
          message: "Failed to load requests: $error",
          onRetry: () => ref.invalidate(landlordRequestsProvider),
        ),
      ),
    );
  }
}
