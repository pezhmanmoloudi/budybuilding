import 'package:flutter/material.dart';

import '../data/athlete_repository.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../utils/text_utils.dart';
import '../widgets/section_card.dart';

class AthleteFormScreen extends StatefulWidget {
  const AthleteFormScreen({super.key, required this.repository, this.athlete});

  final AthleteRepository repository;
  final Athlete? athlete;

  @override
  State<AthleteFormScreen> createState() => _AthleteFormScreenState();
}

class _AthleteFormScreenState extends State<AthleteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _firstName = TextEditingController(text: widget.athlete?.firstName);
  late final _lastName = TextEditingController(text: widget.athlete?.lastName);
  late final _phone = TextEditingController(text: widget.athlete?.phone);
  late final _email = TextEditingController(text: widget.athlete?.email);
  bool _saving = false;

  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  bool get _isEditing => widget.athlete != null;

  @override
  void dispose() {
    for (final controller in [_firstName, _lastName, _phone, _email]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    final phone = normalizeDigits(_phone.text).trim();
    final email = _email.text.trim();
    final athlete = Athlete(
      id: widget.athlete?.id,
      firstName: _firstName.text.trim(),
      lastName: _lastName.text.trim(),
      phone: phone.isEmpty ? null : phone,
      email: email.isEmpty ? null : email,
      createdAt: widget.athlete?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      final id = await widget.repository.saveAthlete(athlete);
      if (mounted) Navigator.of(context).pop(id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(S.of(context).saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    const gap = SizedBox(height: 14);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: s.cancel,
          icon: const Icon(Icons.close),
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        title: Text(_isEditing ? s.editAthlete : s.addAthlete),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            SectionCard(
              title: s.details,
              icon: Icons.person_outline,
              child: Column(
                children: [
                  TextFormField(
                    key: const Key('field_first_name'),
                    controller: _firstName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: fieldDecoration(s.firstName, Icons.badge_outlined),
                    validator: (value) => (value == null || value.trim().isEmpty) ? s.requiredField : null,
                  ),
                  gap,
                  TextFormField(
                    key: const Key('field_last_name'),
                    controller: _lastName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: fieldDecoration(s.lastName, Icons.badge_outlined),
                  ),
                  gap,
                  TextFormField(
                    key: const Key('field_phone'),
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: fieldDecoration(s.phone, Icons.phone_outlined),
                  ),
                  gap,
                  TextFormField(
                    key: const Key('field_email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    decoration: fieldDecoration(s.email, Icons.email_outlined),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      return text.isEmpty || _emailPattern.hasMatch(text) ? null : s.invalidEmail;
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('cancel'),
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: Text(s.cancel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const Key('save'),
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(s.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
