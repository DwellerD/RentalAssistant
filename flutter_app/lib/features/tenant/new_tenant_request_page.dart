import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../../data/tenant_repository.dart";
import "tenant_requests_page.dart";

final tenantMembershipsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  return ref.watch(tenantRepositoryProvider).loadMemberships();
});

class NewTenantRequestPage extends ConsumerStatefulWidget {
  const NewTenantRequestPage({super.key});

  @override
  ConsumerState<NewTenantRequestPage> createState() =>
      _NewTenantRequestPageState();
}

class _NewTenantRequestPageState extends ConsumerState<NewTenantRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _categoryController = TextEditingController();
  final _roomController = TextEditingController();
  final _entryController = TextEditingController(text: "allow_entry");
  final _notesController = TextEditingController();

  String _urgency = "medium";
  String? _unitId;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _roomController.dispose();
    _entryController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_unitId == null || _unitId!.isEmpty) {
      setState(() {
        _error = "Select a unit.";
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      await ref
          .read(tenantRepositoryProvider)
          .createRequest(
            unitId: _unitId!,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            urgency: _urgency,
            category: _categoryController.text.trim().isEmpty
                ? null
                : _categoryController.text.trim(),
            roomLocation: _roomController.text.trim().isEmpty
                ? null
                : _roomController.text.trim(),
            entryPreference: _entryController.text.trim().isEmpty
                ? null
                : _entryController.text.trim(),
            tenantNotes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );

      ref.invalidate(tenantRequestsProvider);
      if (mounted) {
        context.go("/tenant/requests");
      }
    } catch (error) {
      setState(() {
        _error = "Failed to submit request: $error";
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final membershipsAsync = ref.watch(tenantMembershipsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text("Submit maintenance request")),
      body: membershipsAsync.when(
        data: (memberships) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _unitId,
                      decoration: const InputDecoration(labelText: "Unit"),
                      items: memberships.map((row) {
                        final unit = row["units"] as Map<String, dynamic>?;
                        final property =
                            unit?["properties"] as Map<String, dynamic>?;
                        final label =
                            "${property?["name"] ?? "Property"} - Unit ${unit?["unit_label"] ?? "?"}";
                        return DropdownMenuItem(
                          value: row["unit_id"] as String,
                          child: Text(label),
                        );
                      }).toList(),
                      onChanged: (value) => setState(() => _unitId = value),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: "Title"),
                      validator: (value) =>
                          (value == null || value.trim().length < 5)
                          ? "Use at least 5 characters"
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _descriptionController,
                      minLines: 4,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: "Description",
                      ),
                      validator: (value) =>
                          (value == null || value.trim().length < 20)
                          ? "Use at least 20 characters"
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _urgency,
                      decoration: const InputDecoration(labelText: "Urgency"),
                      items: const [
                        DropdownMenuItem(value: "low", child: Text("Low")),
                        DropdownMenuItem(
                          value: "medium",
                          child: Text("Medium"),
                        ),
                        DropdownMenuItem(value: "high", child: Text("High")),
                        DropdownMenuItem(
                          value: "emergency",
                          child: Text("Emergency"),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _urgency = value ?? "medium"),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _categoryController,
                      decoration: const InputDecoration(labelText: "Category"),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _roomController,
                      decoration: const InputDecoration(
                        labelText: "Room/location",
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _entryController,
                      decoration: const InputDecoration(
                        labelText: "Entry preference",
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesController,
                      decoration: const InputDecoration(
                        labelText: "Additional notes",
                      ),
                      minLines: 2,
                      maxLines: 4,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _isSaving ? null : _submit,
                      child: Text(
                        _isSaving ? "Submitting..." : "Submit request",
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text("Failed to load units: $error")),
      ),
    );
  }
}
