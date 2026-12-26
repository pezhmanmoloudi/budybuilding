import 'package:flutter/material.dart';

import '../data/athlete_repository.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../services/file_storage.dart';
import '../utils/record_search.dart';
import '../utils/text_utils.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/media_thumbnail.dart';
import 'athlete_form_screen.dart';
import 'measurement_form_screen.dart';

class AthleteDetailScreen extends StatefulWidget {
  const AthleteDetailScreen({super.key, required this.athleteId, required this.repository, required this.storage});

  final int athleteId;
  final AthleteRepository repository;
  final FileStorage storage;

  @override
  State<AthleteDetailScreen> createState() => _AthleteDetailScreenState();
}

class _AthleteDetailScreenState extends State<AthleteDetailScreen> {
  final _searchController = TextEditingController();
  final _selectedIds = <int>{};
  RecordSort _sort = RecordSort.newest;
  Athlete? _athlete;
  Map<int?, List<Attachment>> _attachmentsByRecord = const {};
  List<Measurement> _measurements = const [];
  bool _loading = true;

  bool get _selecting => _selectedIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final athlete = await widget.repository.getAthlete(widget.athleteId);
    final attachments = await widget.repository.attachmentsOf(widget.athleteId);
    final measurements = await widget.repository.measurementsOf(widget.athleteId);
    if (!mounted) return;
    final byRecord = <int?, List<Attachment>>{};
    for (final attachment in attachments) {
      byRecord.putIfAbsent(attachment.measurementId, () => []).add(attachment);
    }
    setState(() {
      _athlete = athlete;
      _attachmentsByRecord = byRecord;
      _measurements = measurements;
      _loading = false;
      _selectedIds.retainAll(measurements.map((measurement) => measurement.id));
    });
  }

  List<Attachment> _attachmentsOf(Measurement measurement) => _attachmentsByRecord[measurement.id] ?? const [];

  void _toggleSelection(Measurement measurement) {
    final id = measurement.id;
    if (id == null) return;
    setState(() {
      if (!_selectedIds.remove(id)) _selectedIds.add(id);
    });
  }

  void _clearSelection() => setState(_selectedIds.clear);

  Future<void> _edit(Athlete athlete) async {
    final savedId = await Navigator.of(context).push<int>(
      MaterialPageRoute(builder: (_) => AthleteFormScreen(repository: widget.repository, athlete: athlete)),
    );
    if (savedId != null) await _load();
  }

  Future<void> _openMeasurement([Measurement? measurement]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MeasurementFormScreen(
          repository: widget.repository,
          storage: widget.storage,
          athleteId: widget.athleteId,
          measurement: measurement,
          attachments: measurement == null ? const [] : _attachmentsOf(measurement),
        ),
      ),
    );
    if (changed == true) await _load();
  }

  Future<void> _deleteSelected() async {
    final s = S.of(context);
    final ids = _selectedIds.toList();
    if (!await confirmDelete(context, title: s.deleteRecordTitle)) return;
    await widget.repository.deleteMeasurements(ids);
    if (!mounted) return;
    _clearSelection();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.deletedCount(ids.length))));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final athlete = _athlete;
    final visible = sortRecords(
      _measurements.where((measurement) => matchesRecordQuery(measurement, _searchController.text)),
      _sort,
    );
    if (_loading || athlete == null) {
      return Scaffold(
        appBar: AppBar(leading: const BackButton()),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.person_off_outlined, title: s.notFound),
      );
    }

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _clearSelection();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _selecting
              ? IconButton(tooltip: s.clearSelection, icon: const Icon(Icons.close), onPressed: _clearSelection)
              : const BackButton(),
          title: Text(
            _selecting ? s.selectedCount(_selectedIds.length) : athlete.fullName,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            if (_selecting)
              IconButton(
                key: const Key('trash'),
                tooltip: s.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: _deleteSelected,
                style: IconButton.styleFrom(foregroundColor: scheme.error, backgroundColor: scheme.errorContainer),
              )
            else
              IconButton(
                key: const Key('edit'),
                tooltip: s.edit,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _edit(athlete),
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            _ProfileCard(athlete: athlete),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${s.records} (${s.digits(_measurements.length)})',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (!_selecting)
                    IconButton.filledTonal(
                      key: const Key('add_record'),
                      tooltip: s.addRecord,
                      onPressed: _openMeasurement,
                      icon: const Icon(Icons.add),
                    ),
                ],
              ),
            ),
            if (_measurements.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('record_search'),
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: s.searchRecordsHint,
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: s.clearSearch,
                                  icon: const Icon(Icons.close),
                                  onPressed: _searchController.clear,
                                ),
                          filled: true,
                          fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.7),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                          border:
                              OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    PopupMenuButton<RecordSort>(
                      key: const Key('record_sort'),
                      tooltip: s.sortBy,
                      initialValue: _sort,
                      onSelected: (sort) => setState(() => _sort = sort),
                      itemBuilder: (context) => [
                        for (final sort in RecordSort.values)
                          PopupMenuItem(value: sort, child: Text(s.recordSortLabel(sort))),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.sort, size: 18, color: scheme.primary),
                            const SizedBox(width: 6),
                            Text(s.recordSortLabel(_sort), style: TextStyle(color: scheme.primary)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_measurements.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 32),
                child: EmptyState(icon: Icons.straighten, title: s.noRecords),
              )
            else if (visible.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 32),
                child: EmptyState(icon: Icons.search_off, title: s.noRecordResults),
              ),
            for (final measurement in visible)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _MeasurementCard(
                  measurement: measurement,
                  attachments: _attachmentsOf(measurement),
                  storage: widget.storage,
                  selected: _selectedIds.contains(measurement.id),
                  onLongPress: () => _toggleSelection(measurement),
                  onTap: () => _selecting ? _toggleSelection(measurement) : _openMeasurement(measurement),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.athlete});

  final Athlete athlete;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = athlete.fullName.trim();
    final initial = name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
              child: Text(initial, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                  if (athlete.phone != null)
                    Row(
                      children: [
                        Icon(Icons.phone_outlined, size: 16, color: scheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(s.digits(athlete.phone!), textDirection: TextDirection.ltr),
                      ],
                    ),
                  if (athlete.email != null)
                    Row(
                      children: [
                        Icon(Icons.email_outlined, size: 16, color: scheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Flexible(
                          child:
                              Text(athlete.email!, textDirection: TextDirection.ltr, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                    ),
                  Text(
                    '${s.addedOn}: ${s.date(athlete.createdAt)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MeasurementCard extends StatelessWidget {
  const _MeasurementCard({
    required this.measurement,
    required this.attachments,
    required this.storage,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  static const _previewCount = 4;

  final Measurement measurement;
  final List<Attachment> attachments;
  final FileStorage storage;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bmi = measurement.bmi;
    final notes = measurement.notes;
    final media = attachments.where((attachment) => attachment.isMedia).toList();
    final documentCount = attachments.length - media.length;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? scheme.primary : scheme.outlineVariant.withValues(alpha: 0.6),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(selected ? Icons.check_circle : Icons.event_outlined, size: 18, color: scheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              measurement.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            s.date(measurement.recordedAt),
                            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    if (media.isNotEmpty) _CountChip(icon: Icons.photo_library_outlined, count: media.length),
                    if (documentCount > 0) ...[
                      const SizedBox(width: 6),
                      _CountChip(icon: Icons.description_outlined, count: documentCount),
                    ],
                  ],
                ),
                if (measurement.values.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final field in MeasureField.values)
                        if (measurement[field] case final value?)
                          _Stat(label: s.measureLabel(field), value: s.digits(formatNumber(value))),
                    ],
                  ),
                ],
                if (bmi != null) ...[
                  const SizedBox(height: 10),
                  _BmiBanner(bmi: bmi),
                ],
                if (media.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final attachment in media.take(_previewCount))
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: SizedBox.square(
                            dimension: 56,
                            child: MediaThumbnail(attachment: attachment, storage: storage),
                          ),
                        ),
                    ],
                  ),
                ],
                if (notes != null) ...[
                  const SizedBox(height: 10),
                  Text(notes, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.icon, required this.count});

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(S.of(context).digits(count), style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _BmiBanner extends StatelessWidget {
  const _BmiBanner({required this.bmi});

  final double? bmi;

  static Color _colorFor(BmiCategory category) => switch (category) {
        BmiCategory.underweight => const Color(0xFF1E88E5),
        BmiCategory.normal => const Color(0xFF2E7D32),
        BmiCategory.overweight => const Color(0xFFEF6C00),
        BmiCategory.obese => const Color(0xFFC62828),
      };

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final value = bmi;
    if (value == null) {
      return Text(s.bmiUnavailable, style: theme.textTheme.bodySmall);
    }
    final category = BmiCategory.of(value);
    final color = _colorFor(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(Icons.speed, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(s.bmi, style: theme.textTheme.titleSmall)),
          Text(
            s.digits(value.toStringAsFixed(1)),
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: color),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
            child: Text(s.bmiLabel(category), style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
