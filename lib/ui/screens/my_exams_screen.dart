import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/exam_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/exam.dart';
import '../../state/phasecue_store.dart';
import '../widgets/exam_card.dart';
import '../widgets/stat_card.dart';

class MyExamsScreen extends StatefulWidget {
  const MyExamsScreen({
    super.key,
    this.initialFilter = 'all',
    required this.onOpenExam,
    required this.onAddExam,
    required this.onEditExam,
  });

  final String initialFilter;
  final void Function(Exam exam) onOpenExam;
  final VoidCallback onAddExam;
  final void Function(Exam exam) onEditExam;

  @override
  State<MyExamsScreen> createState() => _MyExamsScreenState();
}

class _MyExamsScreenState extends State<MyExamsScreen> {
  final _searchCtrl = TextEditingController();
  late String _statusTab;
  String _categoryFilter = '';
  String _sortMode = 'dateAsc';

  @override
  void initState() {
    super.initState();
    _statusTab = widget.initialFilter;
  }

  @override
  void didUpdateWidget(covariant MyExamsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilter != widget.initialFilter) {
      _statusTab = widget.initialFilter;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final query = _searchCtrl.text.trim().toLowerCase();

    final categories = <String>{
      ...ExamConstants.defaultCategories,
      ...store.settings.customCategories,
      ...store.exams.map((e) => e.category).where((c) => c.isNotEmpty),
    }.toList();

    final effectiveCategoryFilter =
        _categoryFilter.isNotEmpty && categories.contains(_categoryFilter)
            ? _categoryFilter
            : '';
    if (effectiveCategoryFilter != _categoryFilter) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _categoryFilter != effectiveCategoryFilter) {
          setState(() => _categoryFilter = effectiveCategoryFilter);
        }
      });
    }

    final filtered = store.exams.where((e) {
      if (_statusTab == 'archived') {
        if (!e.isArchived) return false;
      } else {
        if (e.isArchived) return false;
        if (_statusTab == 'favorites' && !e.isFavorite) return false;
        if (_statusTab == 'upcoming' &&
            e.status != 'upcoming' &&
            e.status != 'confirmed' &&
            e.status != 'tentative' &&
            e.status != 'dateAwaited') {
          return false;
        }
        if (_statusTab != 'all' &&
            _statusTab != 'favorites' &&
            _statusTab != 'upcoming' &&
            e.status != _statusTab) {
          return false;
        }
      }
      if (effectiveCategoryFilter.isNotEmpty &&
          e.category != effectiveCategoryFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final match = e.name.toLowerCase().contains(query) ||
            e.organization.toLowerCase().contains(query) ||
            e.advtNumber.toLowerCase().contains(query) ||
            e.category.toLowerCase().contains(query);
        if (!match) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      switch (_sortMode) {
        case 'dateDesc':
          final da = a.examDate ?? DateTime(1900);
          final db = b.examDate ?? DateTime(1900);
          return db.compareTo(da);
        case 'nameAsc':
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case 'priorityDesc':
          return _priorityWeight(b.priority)
              .compareTo(_priorityWeight(a.priority));
        case 'updatedDesc':
          return b.updatedAt.compareTo(a.updatedAt);
        case 'dateAsc':
        default:
          final da = a.examDate ?? DateTime(2100);
          final db = b.examDate ?? DateTime(2100);
          return da.compareTo(db);
      }
    });

    final tabs = [
      ('all', l10n.tr('all')),
      ('upcoming', l10n.tr('upcomingExams')),
      ('ongoing', l10n.tr('ongoingExams')),
      ('completed', l10n.tr('completedExams')),
      ('postponed', l10n.tr('postponedExams')),
      ('cancelled', l10n.tr('cancelledExams')),
      ('favorites', l10n.tr('favorites')),
      ('archived', l10n.tr('archived')),
    ];

    final hPad = ResponsiveLayout.horizontalPadding(context);

    return ResponsiveCenterBox(
      maxWidth: 1440,
      child: Padding(
        padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      hintText: l10n.tr('searchExamsHint'),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<String>(
                  tooltip: l10n.tr('sortBy'),
                  icon: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: context.pcCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.pcBorder),
                    ),
                    child: const Icon(Icons.sort_rounded, size: 20),
                  ),
                  onSelected: (v) => setState(() => _sortMode = v),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                        value: 'dateAsc',
                        child: Text(l10n.tr('sortByDateAsc'))),
                    PopupMenuItem(
                        value: 'dateDesc',
                        child: Text(l10n.tr('sortByDateDesc'))),
                    PopupMenuItem(
                        value: 'nameAsc',
                        child: Text(l10n.tr('sortByNameAsc'))),
                    PopupMenuItem(
                        value: 'priorityDesc',
                        child: Text(l10n.tr('sortByPriorityDesc'))),
                    PopupMenuItem(
                        value: 'updatedDesc',
                        child: Text(l10n.tr('sortByUpdatedDesc'))),
                  ],
                ),
                const SizedBox(width: 6),
                PopupMenuButton<String>(
                  tooltip: l10n.tr('filterBy'),
                  icon: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: effectiveCategoryFilter.isNotEmpty
                          ? AppColors.royalPurple.withValues(alpha: 0.25)
                          : context.pcCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.pcBorder),
                    ),
                    child: const Icon(Icons.filter_list_rounded, size: 20),
                  ),
                  onSelected: (v) => setState(() => _categoryFilter = v),
                  itemBuilder: (_) => [
                    PopupMenuItem(value: '', child: Text(l10n.tr('all'))),
                    ...categories.map(
                      (c) => PopupMenuItem(
                        value: c,
                        child: Text(l10n.examCategoryLabel(c)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < tabs.length; i++) ...[
                    ChoiceChip(
                      label: Text(tabs[i].$2),
                      selected: _statusTab == tabs[i].$1,
                      onSelected: (_) =>
                          setState(() => _statusTab = tabs[i].$1),
                    ),
                    if (i < tabs.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtered.isEmpty
                  ? SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 42),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.event_note_outlined,
                                size: 48,
                                color: context.pcTextSecondary,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                store.exams.isEmpty
                                    ? l10n.tr('noExamsYet')
                                    : l10n.tr('noMatchingExams'),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                alignment: WrapAlignment.center,
                                children: [
                                  if (store.exams.isNotEmpty &&
                                      (_statusTab != 'all' ||
                                          effectiveCategoryFilter.isNotEmpty ||
                                          query.isNotEmpty))
                                    OutlinedButton.icon(
                                      onPressed: () => setState(() {
                                        _statusTab = 'all';
                                        _categoryFilter = '';
                                        _searchCtrl.clear();
                                      }),
                                      icon: const Icon(Icons.refresh_rounded,
                                          size: 18),
                                      label: Text(l10n.tr('resetFilters')),
                                    ),
                                  GradientActionButton(
                                    label: '+ ${l10n.tr('addNewExam')}',
                                    onPressed: widget.onAddExam,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 96),
                      child: AdaptiveIntrinsicGrid(
                        columnsForWidth: (w) =>
                            w >= 1100 ? 3 : (w >= 640 ? 2 : 1),
                        spacing: 12,
                        runSpacing: 12,
                        children: filtered
                            .map((exam) => _buildCard(store, exam))
                            .toList(),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(PhaseCueStore store, Exam exam) {
    final stages = store.stagesForExam(exam.id);
    final completed = stages.where((s) => s.isCompleted).length;
    final l10n = store.l10n;
    return ExamCard(
      exam: exam,
      l10n: l10n,
      stageCount: stages.length,
      completedStageCount: completed,
      countdownFormat: store.settings.defaultCountdownFormat,
      onTap: () => widget.onOpenExam(exam),
      onToggleFavorite: () async {
        try {
          await store.toggleExamFavorite(exam);
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.tr('errorGeneric'))),
            );
          }
        }
      },
      onEdit: () => widget.onEditExam(exam),
      onDuplicate: () async {
        try {
          await store.duplicateExam(exam);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.tr('examDuplicated'))),
            );
          }
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.tr('errorGeneric'))),
            );
          }
        }
      },
      onArchive: () async {
        try {
          await store.toggleExamArchived(exam);
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.tr('errorGeneric'))),
            );
          }
        }
      },
      onDelete: () => _confirmDelete(store, exam),
    );
  }

  Future<void> _confirmDelete(PhaseCueStore store, Exam exam) async {
    final l10n = store.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tr('deleteExamConfirmTitle')),
        content: Text(l10n.tr('deleteExamConfirmBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.cancelled),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.tr('delete')),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await store.deleteExam(exam.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.tr('examDeleted'))),
          );
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.tr('errorGeneric'))),
          );
        }
      }
    }
  }

  int _priorityWeight(String p) {
    switch (p) {
      case 'critical':
        return 4;
      case 'high':
        return 3;
      case 'medium':
        return 2;
      default:
        return 1;
    }
  }
}
