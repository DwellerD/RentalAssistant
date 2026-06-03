import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "../../data/landlord_repository.dart";
import "../shared/async_state_view.dart";
import "landlord_scaffold.dart";

final landlordQuotesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return ref.watch(landlordRepositoryProvider).loadQuotePackets();
});

class LandlordQuotesPage extends ConsumerWidget {
  const LandlordQuotesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotesAsync = ref.watch(landlordQuotesProvider);

    return LandlordScaffold(
      title: "Quote Packets",
      child: quotesAsync.when(
        data: (quotes) => ListView.builder(
          itemCount: quotes.length,
          itemBuilder: (context, index) {
            final quote = quotes[index];
            return ListTile(
              leading: const Icon(Icons.request_quote_outlined),
              title: Text(
                (quote["contractor_name"] ?? "Draft packet") as String,
              ),
              subtitle: Text(
                "Status: ${quote["status"]} | Request: ${quote["maintenance_request_id"]}",
              ),
            );
          },
        ),
        loading: () => const AsyncStateView(),
        error: (error, _) => AsyncStateView(
          message: "Failed to load quote packets: $error",
          onRetry: () => ref.invalidate(landlordQuotesProvider),
        ),
      ),
    );
  }
}
