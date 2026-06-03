import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "../../data/landlord_repository.dart";
import "../shared/async_state_view.dart";
import "landlord_scaffold.dart";

final landlordInventoryProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return ref.watch(landlordRepositoryProvider).loadAssets();
});

class LandlordInventoryPage extends ConsumerWidget {
  const LandlordInventoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assetsAsync = ref.watch(landlordInventoryProvider);

    return LandlordScaffold(
      title: "Inventory",
      child: assetsAsync.when(
        data: (assets) => ListView.builder(
          itemCount: assets.length,
          itemBuilder: (context, index) {
            final asset = assets[index];
            return ListTile(
              leading: const Icon(Icons.precision_manufacturing_outlined),
              title: Text((asset["name"] ?? "Asset") as String),
              subtitle: Text(
                "${asset["category"]} | Warranty: ${asset["warranty_expires_on"] ?? "n/a"}",
              ),
            );
          },
        ),
        loading: () => const AsyncStateView(),
        error: (error, _) => AsyncStateView(
          message: "Failed to load inventory: $error",
          onRetry: () => ref.invalidate(landlordInventoryProvider),
        ),
      ),
    );
  }
}
