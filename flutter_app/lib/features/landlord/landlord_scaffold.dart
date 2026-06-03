import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../../core/supabase/supabase_providers.dart";

class LandlordScaffold extends ConsumerWidget {
  const LandlordScaffold({super.key, required this.title, required this.child});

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
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(child: Text("Landlord Workspace")),
            ListTile(
              title: const Text("Dashboard"),
              onTap: () => context.go("/landlord"),
            ),
            ListTile(
              title: const Text("Properties"),
              onTap: () => context.go("/landlord/properties"),
            ),
            ListTile(
              title: const Text("Requests"),
              onTap: () => context.go("/landlord/requests"),
            ),
            ListTile(
              title: const Text("Reminders"),
              onTap: () => context.go("/landlord/reminders"),
            ),
            ListTile(
              title: const Text("Inventory"),
              onTap: () => context.go("/landlord/inventory"),
            ),
            ListTile(
              title: const Text("Quotes"),
              onTap: () => context.go("/landlord/quotes"),
            ),
          ],
        ),
      ),
      body: child,
    );
  }
}
