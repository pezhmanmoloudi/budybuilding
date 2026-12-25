import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../data/athlete_repository.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../services/file_storage.dart';
import '../utils/text_utils.dart';
import '../widgets/document_tile.dart';
import '../widgets/empty_state.dart';
import '../widgets/media_thumbnail.dart';
import 'athlete_form_screen.dart';
import 'measurement_form_screen.dart';
import 'media_viewer_screen.dart';

class AthleteDetailScreen extends StatefulWidget {
  const AthleteDetailScreen({super.key, required this.athleteId, required this.repository, required this.storage});

  final int athleteId;
  final AthleteRepository repository;
  final FileStorage storage;

  @override
  State<AthleteDetailScreen> createState() => _AthleteDetailScreenState();
}

class _AthleteDetailScreenState extends State<AthleteDetailScreen> {
  Athlete? _athlete;
  List<Attachment> _attachments = const [];
  List<Measurement> _measurements = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final athlete = await widget.repository.getAthlete(widget.athleteId);
    final attachments = await widget.repository.attachmentsOf(widget.athleteId);
    final measurements = await widget.repository.measurementsOf(widget.athleteId);
    if (!mounted) return;
    setState(() {
      _athlete = athlete;
      _attachments = attachments;
      _measurements = measurements;
      _loading = false;
    });
  }

  Future<void> _edit(Athlete athlete) async {
    final savedId = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => AthleteFormScreen(
          repository: widget.repository,
          storage: widget.storage,
          athlete: athlete,
          attachments: _attachments,
        ),
      ),
    );
    if (savedId != null) await _load();
  }

  Future<void> _openMeasurement([Measurement? measurement]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MeasurementFormScreen(
          repository: widget.repository,
          athleteId: widget.athleteId,
          measurement: measurement,
        ),
      ),
    );
    if (changed == true) await _load();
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

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final athlete = _athlete;
    if (_loading || athlete == null) {
      return Scaffold(
        appBar: AppBar(leading: const BackButton()),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : EmptyState(icon: Icons.person_off_outlined, title: s.notFound),
      );
    }

    final media = _attachments.where((attachment) => attachment.isMedia).toList();
    final documents = _attachments.where((attachment) => !attachment.isMedia).toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(athlete.fullName, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              key: const Key('edit'),
              tooltip: s.edit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _edit(athlete),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverToBoxAdapter(child: _ProfileCard(athlete: athlete)),
            SliverToBoxAdapter(
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.center,
                tabs: [
                  Tab(
                    icon: const Icon(Icons.straighten),
                    text: '${s.records} (${s.digits(_measurements.length)})',
                  ),
                  Tab(
                    icon: const Icon(Icons.photo_library_outlined),
                    text: '${s.mediaSection} (${s.digits(media.length)})',
                  ),
                  Tab(
                    icon: const Icon(Icons.folder_outlined),
                    text: '${s.documentsSection} (${s.digits(documents.length)})',
                  ),
                ],
              ),
            ),
          ],
          body: TabBarView(
            children: [
              ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _measurements.length + 1,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index > 0) {
                    final measurement = _measurements[index - 1];
                    return _MeasurementCard(measurement: measurement, onTap: () => _openMeasurement(measurement));
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.tonalIcon(
                        key: const Key('add_record'),
                        onPressed: _openMeasurement,
                        icon: const Icon(Icons.add),
                        label: Text(s.addRecord),
                      ),
                      if (_measurements.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 32),
                          child: EmptyState(icon: Icons.straighten, title: s.noRecords),
                        ),
                    ],
                  );
                },
              ),
              media.isEmpty
                  ? EmptyState(icon: Icons.photo_library_outlined, title: s.noMedia)
                  : GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                      ),
                      itemCount: media.length,
                      itemBuilder: (context, index) => MediaThumbnail(
                        attachment: media[index],
                        storage: widget.storage,
                        onTap: () => _openMedia(media, index),
                      ),
                    ),
              documents.isEmpty
                  ? EmptyState(icon: Icons.folder_open_outlined, title: s.noDocuments)
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: documents.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => DocumentTile(
                        attachment: documents[index],
                        onTap: () => _openDocument(documents[index]),
                      ),
                    ),
            ],
          ),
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
  const _MeasurementCard({required this.measurement, required this.onTap});

  final Measurement measurement;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bmi = measurement.bmi;
    final notes = measurement.notes;

    return Material(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.event_outlined, size: 18, color: scheme.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      s.date(measurement.recordedAt),
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Icon(Icons.edit_outlined, size: 18, color: scheme.onSurfaceVariant),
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
              if (notes != null) ...[
                const SizedBox(height: 10),
                Text(notes, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ],
          ),
        ),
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
