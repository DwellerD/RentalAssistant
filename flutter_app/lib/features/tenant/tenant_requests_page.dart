import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../../data/tenant_repository.dart";
import "../shared/async_state_view.dart";
import "tenant_shell.dart";

final tenantRequestsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return ref.watch(tenantRepositoryProvider).loadTenantRequests();
});

class TenantRequestsPage extends ConsumerWidget {
  const TenantRequestsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(tenantRequestsProvider);

    return TenantShell(
      title: "My Requests",
      child: requestsAsync.when(
        data: (requests) {
          if (requests.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("No maintenance requests yet."),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => context.go("/tenant/requests/new"),
                    child: const Text("Submit first request"),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final request = requests[index];
              return ListTile(
                leading: const Icon(Icons.home_repair_service_outlined),
                title: Text((request["title"] ?? "Request") as String),
                subtitle: Text("${request["status"]} | ${request["urgency"]}"),
              );
            },
          );
        },
        loading: () => const AsyncStateView(),
        error: (error, _) => AsyncStateView(
          message: "Failed to load tenant requests: $error",
          onRetry: () => ref.invalidate(tenantRequestsProvider),
        ),
      ),
    );
  }
}
