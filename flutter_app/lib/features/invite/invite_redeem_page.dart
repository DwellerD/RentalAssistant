import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../../data/tenant_repository.dart";

class InviteRedeemPage extends ConsumerStatefulWidget {
  const InviteRedeemPage({super.key, required this.code});

  final String code;

  @override
  ConsumerState<InviteRedeemPage> createState() => _InviteRedeemPageState();
}

class _InviteRedeemPageState extends ConsumerState<InviteRedeemPage> {
  bool _isLoading = false;
  String? _error;

  Future<void> _redeem() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await ref.read(tenantRepositoryProvider).redeemInviteCode(widget.code);
      if (mounted) {
        context.go("/tenant/requests");
      }
    } catch (error) {
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Redeem invite")),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Invite code: ${widget.code}",
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                const Text(
                  "Redeem this code to connect your tenant account to a unit.",
                  textAlign: TextAlign.center,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _isLoading ? null : _redeem,
                  child: Text(_isLoading ? "Redeeming..." : "Redeem invite"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
