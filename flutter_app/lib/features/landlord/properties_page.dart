import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "../../data/landlord_repository.dart";
import "../shared/async_state_view.dart";
import "landlord_scaffold.dart";

final landlordPropertiesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return ref.watch(landlordRepositoryProvider).loadProperties();
});

class LandlordPropertiesPage extends ConsumerWidget {
  const LandlordPropertiesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> createProperty() async {
      final nameController = TextEditingController();
      final cityController = TextEditingController();
      final stateController = TextEditingController();

      final didSubmit = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Create property"),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: "Name"),
                ),
                TextField(
                  controller: cityController,
                  decoration: const InputDecoration(labelText: "City"),
                ),
                TextField(
                  controller: stateController,
                  decoration: const InputDecoration(labelText: "State"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel"),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Create"),
            ),
          ],
        ),
      );

      if (didSubmit != true) {
        return;
      }

      await ref
          .read(landlordRepositoryProvider)
          .createProperty(
            name: nameController.text.trim(),
            city: cityController.text.trim(),
            stateRegion: stateController.text.trim(),
          );
      ref.invalidate(landlordPropertiesProvider);
    }

    final propertiesAsync = ref.watch(landlordPropertiesProvider);

    return LandlordScaffold(
      title: "Properties",
      child: propertiesAsync.when(
        data: (properties) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: createProperty,
                  icon: const Icon(Icons.add),
                  label: const Text("Create property"),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: properties.length,
                itemBuilder: (context, index) {
                  final property = properties[index];
                  final city = property["city"] ?? "";
                  final state = property["state_region"] ?? "";
                  return ListTile(
                    leading: const Icon(Icons.home_work_outlined),
                    title: Text((property["name"] ?? "Property") as String),
                    subtitle: Text("$city $state".trim()),
                  );
                },
              ),
            ),
          ],
        ),
        loading: () => const AsyncStateView(),
        error: (error, _) => AsyncStateView(
          message: "Failed to load properties: $error",
          onRetry: () => ref.invalidate(landlordPropertiesProvider),
        ),
      ),
    );
  }
}
