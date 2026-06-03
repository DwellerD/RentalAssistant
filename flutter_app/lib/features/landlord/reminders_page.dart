import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "../../data/landlord_repository.dart";
import "../shared/async_state_view.dart";
import "landlord_scaffold.dart";

final landlordRemindersProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return ref.watch(landlordRepositoryProvider).loadReminders();
});

class LandlordRemindersPage extends ConsumerWidget {
  const LandlordRemindersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remindersAsync = ref.watch(landlordRemindersProvider);

    return LandlordScaffold(
      title: "Reminders",
      child: remindersAsync.when(
        data: (reminders) => ListView.builder(
          itemCount: reminders.length,
          itemBuilder: (context, index) {
            final reminder = reminders[index];
            return ListTile(
              leading: const Icon(Icons.event_note_outlined),
              title: Text((reminder["title"] ?? "Reminder") as String),
              subtitle: Text(
                "${reminder["reminder_type"]} | Due ${reminder["due_on"]} | ${reminder["status"]}",
              ),
            );
          },
        ),
        loading: () => const AsyncStateView(),
        error: (error, _) => AsyncStateView(
          message: "Failed to load reminders: $error",
          onRetry: () => ref.invalidate(landlordRemindersProvider),
        ),
      ),
    );
  }
}
