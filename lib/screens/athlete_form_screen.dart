import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/athlete_repository.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../services/file_storage.dart';
import '../utils/text_utils.dart';
import '../widgets/document_tile.dart';
import '../widgets/media_thumbnail.dart';

class AthleteFormScreen extends StatefulWidget {
  const AthleteFormScreen({
    super.key,
    required this.repository,
    required this.storage,
    this.athlete,
    this.attachments = const [],
  });

  final AthleteRepository repository;
  final FileStorage storage;
  final Athlete? athlete;
  final List<Attachment> attachments;

  @override
  State<AthleteFormScreen> createState() => _AthleteFormScreenState();
}

class _AthleteFormScreenState extends State<AthleteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final _name = TextEditingController(text: widget.athlete?.fullName);
  late final _phone = TextEditingController(text: widget.athlete?.phone);
  late final _age = TextEditingController(text: widget.athlete?.age?.toString());
  late final _height = TextEditingController(text: _numberText(widget.athlete?.heightCm));
  late final _weight = TextEditingController(text: _numberText(widget.athlete?.weightKg));
  late final List<Attachment> _kept = List.of(widget.attachments);
  final List<Attachment> _added = [];
  final List<Attachment> _removed = [];
  bool _saving = false;
  bool _importing = false;

  bool get _isEditing => widget.athlete != null;
  List<Attachment> get _all => [..._kept, ..._added];

  static String? _numberText(double? value) => value == null ? null : formatNumber(value);

  @override
  void dispose() {
    for (final controller in [_name, _phone, _age, _height, _weight]) {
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

  String? _validateNumber(String? value, {required double min, required double max, bool integer = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final number = parseLocalizedNumber(text);
    final valid = number != null && number >= min && number <= max && (!integer || number == number.roundToDouble());
    return valid ? null : S.of(context).invalidNumber;
  }

  Future<void> _save() async {
    if (_saving || _importing || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    final phone = normalizeDigits(_phone.text).trim();
    final athlete = Athlete(
      id: widget.athlete?.id,
      fullName: _name.text.trim(),
      phone: phone.isEmpty ? null : phone,
      age: parseLocalizedNumber(_age.text)?.round(),
      heightCm: parseLocalizedNumber(_height.text),
      weightKg: parseLocalizedNumber(_weight.text),
      createdAt: widget.athlete?.createdAt ?? now,
      updatedAt: now,
    );
    try {
      final id = await widget.repository.saveAthlete(athlete, added: List.of(_added), removed: List.of(_removed));
      _added.clear();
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
          title: Text(_isEditing ? s.editAthlete : s.addAthlete),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              if (_importing) const Padding(padding: EdgeInsets.only(bottom: 8), child: LinearProgressIndicator()),
              _SectionCard(
                title: s.details,
                icon: Icons.person_outline,
                child: Column(
                  children: [
                    TextFormField(
                      key: const Key('field_name'),
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration(s.fullName, Icons.badge_outlined),
                      validator: (value) => (value == null || value.trim().isEmpty) ? s.requiredField : null,
                    ),
                    gap,
                    TextFormField(
                      key: const Key('field_phone'),
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration(s.phone, Icons.phone_outlined),
                    ),
                    gap,
                    TextFormField(
                      key: const Key('field_age'),
                      controller: _age,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      decoration: _decoration(s.age, Icons.cake_outlined),
                      validator: (value) => _validateNumber(value, min: 1, max: 120, integer: true),
                    ),
                    gap,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: const Key('field_height'),
                            controller: _height,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textInputAction: TextInputAction.next,
                            decoration: _decoration(s.height, Icons.height),
                            validator: (value) => _validateNumber(value, min: 50, max: 260),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            key: const Key('field_weight'),
                            controller: _weight,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textInputAction: TextInputAction.done,
                            decoration: _decoration(s.weight, Icons.monitor_weight_outlined),
                            validator: (value) => _validateNumber(value, min: 20, max: 400),
                          ),
                        ),
                      ],
                    ),
                    gap,
                    ListenableBuilder(
                      listenable: Listenable.merge([_height, _weight]),
                      builder: (context, _) => _BmiPreview(
                        bmi: calculateBmi(parseLocalizedNumber(_height.text), parseLocalizedNumber(_weight.text)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _SectionCard(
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
                                MediaThumbnail(attachment: attachment, storage: widget.storage),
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
              _SectionCard(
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
                        child: DocumentTile(attachment: attachment, onRemove: () => _remove(attachment)),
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
                    onPressed: _saving ? null : _discardAndClose,
                    child: Text(s.cancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('save'),
                    onPressed: _saving || _importing ? null : _save,
                    child: _saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(s.save),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      );
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.icon, required this.child});

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: scheme.primary),
              const SizedBox(width: 8),
              Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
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
      decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(12)),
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
