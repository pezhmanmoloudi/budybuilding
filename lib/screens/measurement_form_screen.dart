import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_filex/open_filex.dart';

import '../data/athlete_repository.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../services/file_storage.dart';
import '../utils/text_utils.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/document_tile.dart';
import '../widgets/media_thumbnail.dart';
import '../widgets/section_card.dart';
import 'media_viewer_screen.dart';

class MeasurementFormScreen extends StatefulWidget {
  const MeasurementFormScreen({
    super.key,
    required this.repository,
    required this.storage,
    required this.athleteId,
    this.measurement,
    this.attachments = const [],
  });

  final AthleteRepository repository;
  final FileStorage storage;
  final int athleteId;
  final Measurement? measurement;
  final List<Attachment> attachments;

  @override
  State<MeasurementFormScreen> createState() => _MeasurementFormScreenState();
}

class _MeasurementFormScreenState extends State<MeasurementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late DateTime _recordedAt = widget.measurement?.recordedAt ?? _today();
  late final Map<MeasureField, TextEditingController> _controllers = {
    for (final field in MeasureField.values)
      field: TextEditingController(text: _numberText(widget.measurement?[field])),
  };
  late final _title = TextEditingController(text: widget.measurement?.title);
  late final _notes = TextEditingController(text: widget.measurement?.notes);
  late final List<Attachment> _kept = List.of(widget.attachments);
  final List<Attachment> _added = [];
  final List<Attachment> _removed = [];
  bool _saving = false;
  bool _importing = false;

  bool get _isEditing => widget.measurement != null;
  List<Attachment> get _all => [..._kept, ..._added];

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
    for (final controller in [_title, ..._controllers.values, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<T?> _pick<T>(Future<T?> Function() picker) async {
    try {
      return await picker();
    } catch (_) {
      if (mounted) _showMessage(S.of(context).pickFailed);
      return null;
    }
  }

  Future<void> _importFiles(List<({String path, String name})> files, AttachmentCategory category) async {
    if (files.isEmpty) return;
    setState(() => _importing = true);
    try {
      for (final file in files) {
        final attachment = await widget.storage.importFile(file.path, category: category, originalName: file.name);
        if (!mounted) {
          await widget.storage.delete(attachment.relPath);
          return;
        }
        setState(() => _added.add(attachment));
      }
    } catch (_) {
      if (mounted) _showMessage(S.of(context).importFailed);
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _capturePhotos() async {
    while (mounted) {
      final shot = await _pick(() => _picker.pickImage(source: ImageSource.camera, imageQuality: 85));
      if (shot == null) return;
      await _importFiles([(path: shot.path, name: shot.name)], AttachmentCategory.media);
      if (!mounted || !await _askTakeAnother()) return;
    }
  }

  Future<bool> _askTakeAnother() async {
    final s = S.of(context);
    final again = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.photo_camera_outlined),
        title: Text(s.photoAdded),
        content: Text(s.takeAnother),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.done)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(s.takeAnotherAction)),
        ],
      ),
    );
    return again ?? false;
  }

  Future<void> _recordVideo() async {
    final video = await _pick(() => _picker.pickVideo(source: ImageSource.camera));
    if (video == null) return;
    await _importFiles([(path: video.path, name: video.name)], AttachmentCategory.media);
  }

  Future<void> _pickFromGallery() async {
    final files = await _pick(() => _picker.pickMultipleMedia(imageQuality: 85));
    if (files == null) return;
    await _importFiles([for (final file in files) (path: file.path, name: file.name)], AttachmentCategory.media);
  }

  Future<void> _pickDocuments() async {
    final result = await _pick(() => FilePicker.platform.pickFiles(allowMultiple: true));
    if (result == null) return;
    await _importFiles(
      [
        for (final file in result.files)
          if (file.path != null) (path: file.path!, name: file.name),
      ],
      AttachmentCategory.document,
    );
  }

  void _remove(Attachment attachment) {
    if (_added.remove(attachment)) {
      widget.storage.delete(attachment.relPath);
    } else if (_kept.remove(attachment)) {
      _removed.add(attachment);
    }
    setState(() {});
  }

  Future<void> _discardAndClose() async {
    final unsaved = List.of(_added);
    _added.clear();
    for (final attachment in unsaved) {
      await widget.storage.delete(attachment.relPath);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _openDocument(Attachment document) async {
    final message = S.of(context).cannotOpen;
    final messenger = ScaffoldMessenger.of(context);
    final result = await OpenFilex.open(widget.storage.resolve(document.relPath).path);
    if (result.type != ResultType.done) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _openMedia(List<Attachment> media, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MediaViewerScreen(items: media, initialIndex: index, storage: widget.storage),
      ),
    );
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
    final valid = number != null && number > 0 && number >= field.min && number <= field.max;
    return valid ? null : S.of(context).invalidNumber;
  }

  Future<void> _save() async {
    if (_saving || _importing || !_formKey.currentState!.validate()) return;
    final notes = _notes.text.trim();
    final values = {
      for (final entry in _controllers.entries)
        if (parseLocalizedNumber(entry.value.text) case final number?) entry.key: number,
    };
    if (values.isEmpty && notes.isEmpty && _all.isEmpty) {
      _showMessage(S.of(context).noDataEntered);
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final measurement = Measurement(
      id: widget.measurement?.id,
      athleteId: widget.athleteId,
      title: _title.text.trim(),
      recordedAt: _recordedAt,
      values: values,
      notes: notes.isEmpty ? null : notes,
      createdAt: widget.measurement?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      await widget.repository.saveMeasurement(measurement, added: List.of(_added), removed: List.of(_removed));
      _added.clear();
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(S.of(context).saveFailed);
    }
  }

  Future<void> _delete() async {
    if (!await confirmDelete(context, title: S.of(context).deleteRecordTitle)) return;
    await widget.repository.deleteMeasurements([widget.measurement!.id!]);
    final unsaved = List.of(_added);
    _added.clear();
    for (final attachment in unsaved) {
      await widget.storage.delete(attachment.relPath);
    }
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
    final media = _all.where((attachment) => attachment.isMedia).toList();
    final documents = _all.where((attachment) => !attachment.isMedia).toList();
    const gap = SizedBox(height: 14);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !_saving) _discardAndClose();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: s.cancel,
            icon: const Icon(Icons.close),
            onPressed: _saving ? null : _discardAndClose,
          ),
          title: Text(_isEditing ? s.editRecord : s.addRecord),
          actions: [
            if (_isEditing)
              IconButton(
                key: const Key('delete_record'),
                tooltip: s.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: _saving || _importing ? null : _delete,
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (_importing) const Padding(padding: EdgeInsets.only(bottom: 8), child: LinearProgressIndicator()),
              SectionCard(
                title: s.measurements,
                icon: Icons.straighten,
                child: Column(
                  children: [
                    TextFormField(
                      key: const Key('field_title'),
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      decoration: fieldDecoration(s.recordTitle, Icons.title),
                      validator: (value) => (value == null || value.trim().isEmpty) ? s.requiredField : null,
                    ),
                    gap,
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
              const SizedBox(height: 16),
              SectionCard(
                title: s.mediaSection,
                icon: Icons.photo_library_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _importing ? null : _capturePhotos,
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(s.takePhoto),
                        ),
                        OutlinedButton.icon(
                          onPressed: _importing ? null : _recordVideo,
                          icon: const Icon(Icons.videocam_outlined),
                          label: Text(s.recordVideo),
                        ),
                        OutlinedButton.icon(
                          onPressed: _importing ? null : _pickFromGallery,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(s.gallery),
                        ),
                      ],
                    ),
                    if (media.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 4,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (final attachment in media)
                            Stack(
                              fit: StackFit.expand,
                              children: [
                                MediaThumbnail(
                                  attachment: attachment,
                                  storage: widget.storage,
                                  onTap: () => _openMedia(media, media.indexOf(attachment)),
                                ),
                                PositionedDirectional(
                                  top: 4,
                                  end: 4,
                                  child: _RemoveBadge(tooltip: s.remove, onTap: () => _remove(attachment)),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                title: s.documentsSection,
                icon: Icons.folder_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: _importing ? null : _pickDocuments,
                        icon: const Icon(Icons.upload_file),
                        label: Text(s.uploadFiles),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(s.documentTypesHint, style: Theme.of(context).textTheme.bodySmall),
                    for (final attachment in documents)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: DocumentTile(
                          attachment: attachment,
                          onTap: () => _openDocument(attachment),
                          onRemove: () => _remove(attachment),
                        ),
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
              onPressed: _saving || _importing ? null : _save,
              child: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(s.save),
            ),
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

class _RemoveBadge extends StatelessWidget {
  const _RemoveBadge({required this.tooltip, required this.onTap});

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.close, size: 16, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
