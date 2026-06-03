import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../../core/supabase/supabase_providers.dart";
import "../../data/profile_repository.dart";
import "../shared/async_state_view.dart";

class RootPage extends ConsumerWidget {
  const RootPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);

    if (session == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("RentalAssistant")),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "RentalAssistant MVP",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Cross-platform Flutter client for landlord and tenant maintenance workflows.",
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => context.go("/login"),
                    child: const Text("Log in"),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => context.go("/signup"),
                    child: const Text("Create landlord account"),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => context.go("/invite"),
                    child: const Text("Have an invite code?"),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final roleAsync = ref.watch(profileRoleProvider);
    return roleAsync.when(
      data: (role) {
        if (role == "landlord") {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.go("/landlord");
            }
          });
          return const Scaffold(body: AsyncStateView());
        }

        if (role == "tenant") {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.go("/tenant/requests");
            }
          });
          return const Scaffold(body: AsyncStateView());
        }

        return Scaffold(
          appBar: AppBar(title: const Text("Complete account setup")),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("No profile role found for this account."),
                  const SizedBox(height: 8),
                  const Text(
                    "Sign out and sign up again as landlord or tenant.",
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      await ref.read(supabaseClientProvider).auth.signOut();
                      if (context.mounted) {
                        context.go("/");
                      }
                    },
                    child: const Text("Sign out"),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => const Scaffold(body: AsyncStateView()),
      error: (error, _) => Scaffold(
        body: AsyncStateView(
          message: "Unable to load profile role: $error",
          onRetry: () => ref.invalidate(profileRoleProvider),
        ),
      ),
    );
  }
}
