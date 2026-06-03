import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../../core/supabase/supabase_providers.dart";

class TenantShell extends ConsumerWidget {
  const TenantShell({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: "Sign out",
            onPressed: () async {
              await ref.read(supabaseClientProvider).auth.signOut();
              if (context.mounted) {
                context.go("/");
              }
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: child,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go("/tenant/requests/new"),
        icon: const Icon(Icons.add),
        label: const Text("New request"),
      ),
    );
  }
}
