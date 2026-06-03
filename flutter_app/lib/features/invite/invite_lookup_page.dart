import "package:flutter/material.dart";
import "package:go_router/go_router.dart";

class InviteLookupPage extends StatefulWidget {
  const InviteLookupPage({super.key});

  @override
  State<InviteLookupPage> createState() => _InviteLookupPageState();
}

class _InviteLookupPageState extends State<InviteLookupPage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Tenant invite code")),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _controller,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: "Invite code",
                    hintText: "Example: QAUNIT102A",
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    final code = _controller.text.trim();
                    if (code.isNotEmpty) {
                      context.go("/invite/$code");
                    }
                  },
                  child: const Text("Continue"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
