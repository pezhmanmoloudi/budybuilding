import 'package:flutter/material.dart';

import '../data/athlete_repository.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../utils/text_utils.dart';
import '../widgets/section_card.dart';

class MeasurementFormScreen extends StatefulWidget {
  const MeasurementFormScreen({super.key, required this.repository, required this.athleteId, this.measurement});

  final AthleteRepository repository;
  final int athleteId;
  final Measurement? measurement;

  @override
  State<MeasurementFormScreen> createState() => _MeasurementFormScreenState();
}

class _MeasurementFormScreenState extends State<MeasurementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _recordedAt = widget.measurement?.recordedAt ?? _today();
  late final Map<MeasureField, TextEditingController> _controllers = {
    for (final field in MeasureField.values)
      field: TextEditingController(text: _numberText(widget.measurement?[field])),
  };
  late final _notes = TextEditingController(text: widget.measurement?.notes);
  bool _saving = false;

  bool get _isEditing => widget.measurement != null;

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static String? _numberText(double? value) => value == null ? null : formatNumber(value);

  static IconData _iconOf(MeasureField field) => switch (field) {
        MeasureField.weight => Icons.monitor_weight_outlined,
        MeasureField.height => Icons.height,
        MeasureField.bodyFat => Icons.percent,
        _ => Icons.straighten,
      };

  @override
  void dispose() {
    for (final controller in [..._controllers.values, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _recordedAt,
      firstDate: DateTime(2000),
      lastDate: _today(),
    );
    if (picked != null) setState(() => _recordedAt = picked);
  }

  String? _validateNumber(String? value, MeasureField field) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final number = parseLocalizedNumber(text);
    final valid = number != null && number >= field.min && number <= field.max;
    return valid ? null : S.of(context).invalidNumber;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    final notes = _notes.text.trim();
    final measurement = Measurement(
      id: widget.measurement?.id,
      athleteId: widget.athleteId,
      recordedAt: _recordedAt,
      values: {
        for (final entry in _controllers.entries)
          if (parseLocalizedNumber(entry.value.text) case final number?) entry.key: number,
      },
      notes: notes.isEmpty ? null : notes,
      createdAt: widget.measurement?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      await widget.repository.saveMeasurement(measurement);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.of(context).saveFailed)));
    }
  }

  Future<void> _confirmDelete() async {
    final s = S.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return AlertDialog(
          icon: Icon(Icons.delete_outline, color: scheme.error),
          title: Text(s.deleteRecordTitle),
          content: Text(s.deleteConfirm),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
            FilledButton(
              key: const Key('confirm_delete'),
              style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.delete),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    await widget.repository.deleteMeasurement(widget.measurement!.id!);
    if (mounted) Navigator.of(context).pop(true);
  }

  Widget _numberField(S s, MeasureField field) => TextFormField(
        key: Key('field_${field.name}'),
        controller: _controllers[field],
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        decoration: fieldDecoration(s.measureLabel(field), _iconOf(field)),
        validator: (value) => _validateNumber(value, field),
      );

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    const fields = MeasureField.values;
    const gap = SizedBox(height: 14);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: s.cancel,
          icon: const Icon(Icons.close),
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        title: Text(_isEditing ? s.editRecord : s.addRecord),
        actions: [
          if (_isEditing)
            IconButton(
              key: const Key('delete_record'),
              tooltip: s.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _saving ? null : _confirmDelete,
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            SectionCard(
              title: s.measurements,
              icon: Icons.straighten,
              child: Column(
                children: [
                  InkWell(
                    key: const Key('field_date'),
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: fieldDecoration(s.recordDate, Icons.event_outlined),
                      child: Text(s.date(_recordedAt)),
                    ),
                  ),
                  for (var i = 0; i < fields.length; i += 2) ...[
                    gap,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _numberField(s, fields[i])),
                        const SizedBox(width: 12),
                        Expanded(child: i + 1 < fields.length ? _numberField(s, fields[i + 1]) : const SizedBox()),
                      ],
                    ),
                  ],
                  gap,
                  ListenableBuilder(
                    listenable:
                        Listenable.merge([_controllers[MeasureField.height], _controllers[MeasureField.weight]]),
                    builder: (context, _) => _BmiPreview(
                      bmi: calculateBmi(
                        parseLocalizedNumber(_controllers[MeasureField.height]!.text),
                        parseLocalizedNumber(_controllers[MeasureField.weight]!.text),
                      ),
                    ),
                  ),
                  gap,
                  TextFormField(
                    key: const Key('field_notes'),
                    controller: _notes,
                    minLines: 2,
                    maxLines: 5,
                    decoration: fieldDecoration(s.notes, Icons.notes),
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
          child: FilledButton(
            key: const Key('save'),
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(s.save),
          ),
        ),
      ),
    );
  }
}

class _BmiPreview extends StatelessWidget {
  const _BmiPreview({required this.bmi});

  final double? bmi;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final value = bmi;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration:
          BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(Icons.speed, size: 20, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value == null
                  ? s.bmiUnavailable
                  : '${s.bmi}: ${s.digits(value.toStringAsFixed(1))} · ${s.bmiLabel(BmiCategory.of(value))}',
            ),
          ),
        ],
      ),
    );
  }
}
