import 'package:flutter/material.dart';

import '../data/athlete_repository.dart';
import '../data/models.dart';
import '../l10n/strings.dart';
import '../services/file_storage.dart';
import '../services/settings_controller.dart';
import '../utils/athlete_search.dart';
import '../utils/text_utils.dart';
import '../widgets/app_logo.dart';
import '../widgets/empty_state.dart';
import 'athlete_detail_screen.dart';
import 'athlete_form_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repository, required this.storage, required this.settings});

  final AthleteRepository repository;
  final FileStorage storage;
  final SettingsController settings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _selectedIds = <int>{};
  List<Athlete> _athletes = const [];
  bool _loading = true;
  SortField _sortField = SortField.dateAdded;
  bool _ascending = false;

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
    final athletes = await widget.repository.listAthletes();
    if (!mounted) return;
    setState(() {
      _athletes = athletes;
      _loading = false;
      _selectedIds.retainAll(athletes.map((athlete) => athlete.id));
    });
  }

  void _select(Athlete athlete) {
    final id = athlete.id;
    if (id != null) setState(() => _selectedIds.add(id));
  }

  void _toggleSelection(Athlete athlete) {
    final id = athlete.id;
    if (id == null) return;
    setState(() {
      if (!_selectedIds.remove(id)) _selectedIds.add(id);
    });
  }

  void _clearSelection() => setState(_selectedIds.clear);

  Future<void> _openAthlete(int id) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AthleteDetailScreen(athleteId: id, repository: widget.repository, storage: widget.storage),
      ),
    );
    await _load();
  }

  Future<void> _addAthlete() async {
    final savedId = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => AthleteFormScreen(repository: widget.repository, storage: widget.storage),
      ),
    );
    await _load();
    if (savedId != null && mounted) await _openAthlete(savedId);
  }

  Future<void> _confirmDelete() async {
    final s = S.of(context);
    final ids = _selectedIds.toList();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return AlertDialog(
          icon: Icon(Icons.delete_outline, color: scheme.error),
          title: Text(s.deleteTitle),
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
    await widget.repository.deleteAthletes(ids);
    if (!mounted) return;
    _clearSelection();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.deletedCount(ids.length))));
  }

  Future<void> _chooseLanguage() async {
    final s = S.of(context);
    final current = widget.settings.locale.languageCode;
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(s.language, style: Theme.of(context).textTheme.titleMedium)),
            for (final (code, label) in const [('fa', 'فارسی'), ('en', 'English')])
              ListTile(
                key: Key('lang_$code'),
                leading: CircleAvatar(radius: 18, child: Text(code.toUpperCase(), style: const TextStyle(fontSize: 12))),
                title: Text(label),
                trailing: current == code ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, code),
              ),
          ],
        ),
      ),
    );
    if (selected != null) await widget.settings.setLocale(Locale(selected));
  }

  Future<void> _chooseTheme() async {
    final s = S.of(context);
    final current = widget.settings.themeMode;
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(s.theme, style: Theme.of(context).textTheme.titleMedium)),
            for (final mode in const [ThemeMode.light, ThemeMode.dark, ThemeMode.system])
              ListTile(
                key: Key('theme_${mode.name}'),
                leading: Icon(_themeIcon(mode)),
                title: Text(s.themeLabel(mode)),
                trailing: current == mode ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, mode),
              ),
          ],
        ),
      ),
    );
    if (selected != null) await widget.settings.setThemeMode(selected);
  }

  static IconData _themeIcon(ThemeMode mode) => switch (mode) {
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
        ThemeMode.system => Icons.brightness_auto,
      };

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final visible = sortAthletes(
      _athletes.where((athlete) => matchesQuery(athlete, _searchController.text)),
      _sortField,
      ascending: _ascending,
    );

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _clearSelection();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _selecting
              ? IconButton(tooltip: s.clearSelection, icon: const Icon(Icons.close), onPressed: _clearSelection)
              : null,
          titleSpacing: _selecting ? 0 : 16,
          title: _selecting
              ? Text(s.selectedCount(_selectedIds.length))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppLogo(size: 32),
                    const SizedBox(width: 10),
                    Text(s.appName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
          actions: [
            IconButton(
              key: const Key('trash'),
              tooltip: s.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _selecting ? _confirmDelete : null,
              style: _selecting
                  ? IconButton.styleFrom(foregroundColor: scheme.error, backgroundColor: scheme.errorContainer)
                  : null,
            ),
            IconButton(
              key: const Key('globe'),
              tooltip: s.language,
              icon: const Icon(Icons.language),
              onPressed: _chooseLanguage,
            ),
            IconButton(
              key: const Key('theme'),
              tooltip: s.theme,
              icon: Icon(_themeIcon(widget.settings.themeMode)),
              onPressed: _chooseTheme,
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: TextField(
                key: const Key('search'),
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: s.searchHint,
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
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 4, 8, 0),
              child: Row(
                children: [
                  Text(
                    s.athleteCount(visible.length),
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const Spacer(),
                  PopupMenuButton<SortField>(
                    key: const Key('sort'),
                    tooltip: s.sortBy,
                    initialValue: _sortField,
                    onSelected: (field) => setState(() => _sortField = field),
                    itemBuilder: (context) => [
                      for (final field in SortField.values)
                        PopupMenuItem(value: field, child: Text(s.sortLabel(field))),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.sort, size: 18, color: scheme.primary),
                          const SizedBox(width: 6),
                          Text(s.sortLabel(_sortField), style: TextStyle(color: scheme.primary)),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('sort_direction'),
                    tooltip: _ascending ? s.ascending : s.descending,
                    icon: Icon(_ascending ? Icons.arrow_upward : Icons.arrow_downward, size: 20),
                    onPressed: () => setState(() => _ascending = !_ascending),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildList(s, visible)),
          ],
        ),
        floatingActionButton: _selecting
            ? null
            : FloatingActionButton(
                key: const Key('add'),
                tooltip: s.addAthlete,
                onPressed: _addAthlete,
                child: const Icon(Icons.add),
              ),
      ),
    );
  }

  Widget _buildList(S s, List<Athlete> visible) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_athletes.isEmpty) {
      return EmptyState(icon: Icons.fitness_center, title: s.emptyTitle, subtitle: s.emptySubtitle);
    }
    if (visible.isEmpty) {
      return EmptyState(icon: Icons.search_off, title: s.noResults, subtitle: s.noResultsHint);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      itemCount: visible.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final athlete = visible[index];
        return _AthleteCard(
          athlete: athlete,
          selected: _selectedIds.contains(athlete.id),
          onLongPress: () => _select(athlete),
          onTap: () {
            if (_selecting) {
              _toggleSelection(athlete);
            } else if (athlete.id != null) {
              _openAthlete(athlete.id!);
            }
          },
        );
      },
    );
  }
}

class _AthleteCard extends StatelessWidget {
  const _AthleteCard({required this.athlete, required this.selected, required this.onTap, required this.onLongPress});

  final Athlete athlete;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = athlete.fullName.trim();
    final initial = name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase();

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
            child: Row(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: selected
                      ? CircleAvatar(
                          key: const ValueKey('selected'),
                          backgroundColor: scheme.primary,
                          foregroundColor: scheme.onPrimary,
                          child: const Icon(Icons.check),
                        )
                      : CircleAvatar(
                          key: const ValueKey('initial'),
                          backgroundColor: scheme.secondaryContainer,
                          foregroundColor: scheme.onSecondaryContainer,
                          child: Text(initial, style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (athlete.phone != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          s.digits(athlete.phone!),
                          textDirection: TextDirection.ltr,
                          style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                if (athlete.age != null) _InfoChip(label: '${s.digits(athlete.age!)} ${s.years}'),
                if (athlete.weightKg != null) ...[
                  const SizedBox(width: 6),
                  _InfoChip(label: '${s.digits(formatNumber(athlete.weightKg!))} ${s.kg}'),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
    );
  }
}
