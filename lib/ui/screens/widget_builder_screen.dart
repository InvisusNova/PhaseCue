import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/exam_constants.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/exam.dart';
import '../../data/models/exam_stage.dart';
import '../../data/models/widget_config.dart';
import '../../state/phasecue_store.dart';
import '../widgets/stat_card.dart';
import '../widgets/widget_preview_renderer.dart';

class WidgetBuilderScreen extends StatefulWidget {
  const WidgetBuilderScreen({
    super.key,
    required this.onOpenExam,
  });

  final void Function(Exam exam) onOpenExam;

  @override
  State<WidgetBuilderScreen> createState() => _WidgetBuilderScreenState();
}

class _WidgetBuilderScreenState extends State<WidgetBuilderScreen> {
  final _uuid = const Uuid();
  final _titleCtrl = TextEditingController();

  String? _editingId;
  DateTime? _editingCreatedAt;
  String _widgetType = 'top5Upcoming';
  String _size = 'medium';
  String _themeMode = 'dark';
  String _accentHex = AppColors.toHex(AppColors.electricViolet);
  String _countdownFormat = 'days';
  String _layoutStyle = 'card';
  bool _showStatus = true;
  bool _showDates = true;
  bool _showRemainingDays = true;
  Set<String> _selectedExamIds = {};

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  WidgetConfig _currentDraft(String fallbackTitle) {
    final now = DateTime.now();
    return WidgetConfig(
      id: _editingId ?? 'preview',
      widgetType: _widgetType,
      title: _titleCtrl.text.trim().isEmpty
          ? fallbackTitle
          : _titleCtrl.text.trim(),
      size: _size,
      examIds: _selectedExamIds.toList(),
      themeMode: _themeMode,
      accentColorHex: _accentHex,
      countdownFormat: _countdownFormat,
      layoutStyle: _layoutStyle,
      showStatus: _showStatus,
      showDates: _showDates,
      showRemainingDays: _showRemainingDays,
      createdAt: _editingCreatedAt ?? now,
      updatedAt: now,
    );
  }

  void _resetForm() {
    _editingId = null;
    _editingCreatedAt = null;
    _titleCtrl.clear();
    _widgetType = 'top5Upcoming';
    _size = 'medium';
    _themeMode = 'dark';
    _accentHex = AppColors.toHex(AppColors.electricViolet);
    _countdownFormat = 'days';
    _layoutStyle = 'card';
    _showStatus = true;
    _showDates = true;
    _showRemainingDays = true;
    _selectedExamIds = {};
  }

  void _loadIntoEditor(WidgetConfig w) {
    setState(() {
      _editingId = w.id;
      _editingCreatedAt = w.createdAt;
      _titleCtrl.text = w.title;
      _widgetType = w.widgetType;
      _size = w.size;
      _themeMode = w.themeMode;
      _accentHex = w.accentColorHex;
      _countdownFormat = ExamConstants.countdownFormats.contains(w.countdownFormat)
          ? w.countdownFormat
          : ExamConstants.countdownFormats.first;
      _layoutStyle = w.layoutStyle;
      _showStatus = w.showStatus;
      _showDates = w.showDates;
      _showRemainingDays = w.showRemainingDays;
      _selectedExamIds = w.examIds.toSet();
    });
  }

  Future<void> _confirmDeleteWidget(
    PhaseCueStore store,
    WidgetConfig w,
    AppLocalizations l10n,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.tr('deleteConfirmTitle')),
        content: Text(l10n.tr('deleteConfirmGeneric')),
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
    if (ok != true) return;
    try {
      await store.deleteWidgetConfig(w.id);
      if (!mounted) return;
      if (_editingId == w.id) {
        setState(_resetForm);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final stagesByExam = <String, List<ExamStage>>{};
    for (final s in store.stages) {
      stagesByExam.putIfAbsent(s.examId, () => []).add(s);
    }

    final draft = _currentDraft(l10n.widgetTypeLabel(_widgetType));

    final pad = ResponsiveLayout.horizontalPadding(context);

    final nativeGuideCard = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.royalPurple.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.electricViolet.withValues(alpha: 0.4)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final syncBtn = TextButton.icon(
            onPressed: () async {
              await store.syncWidgetsManually();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.tr('nativeWidgetsSynced'))),
                );
              }
            },
            icon: const Icon(Icons.sync_rounded, size: 17),
            label: Text(l10n.tr('syncNativeWidgets')),
          );
          final textContent = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.tr('nativeWidgetGuideTitle'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.tr('nativeWidgetGuideBody'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
          if (constraints.maxWidth < 480) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.widgets_rounded, color: context.pcGoldText),
                    const SizedBox(width: 10),
                    Expanded(child: textContent),
                  ],
                ),
                const SizedBox(height: 6),
                Align(alignment: Alignment.centerRight, child: syncBtn),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.widgets_rounded, color: context.pcGoldText),
              const SizedBox(width: 10),
              Expanded(child: textContent),
              const SizedBox(width: 8),
              syncBtn,
            ],
          );
        },
      ),
    );

    final previewSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.tr('widgetPreview'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        Center(
          child: WidgetPreviewRenderer(
            config: draft,
            allExams: store.exams,
            top5Exams: store.top5UpcomingExams(),
            stagesByExam: stagesByExam,
            l10n: l10n,
            onTapExam: widget.onOpenExam,
          ),
        ),
      ],
    );

    final customizerCard = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.pcSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.pcBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.tr('widgetBuilderTitle'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleCtrl,
            decoration: InputDecoration(
              labelText: l10n.tr('widgetBuilderTitle'),
              hintText: l10n.widgetTypeLabel(_widgetType),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          Text(l10n.tr('widgetType'),
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ExamConstants.widgetTypes.map((wt) {
              return ChoiceChip(
                label: Text(l10n.widgetTypeLabel(wt),
                    style: const TextStyle(fontSize: 12)),
                selected: _widgetType == wt,
                onSelected: (_) => setState(() => _widgetType = wt),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text(l10n.tr('widgetSize'),
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ExamConstants.widgetSizes.map((sz) {
              return ChoiceChip(
                label: Text(l10n.widgetSizeLabel(sz)),
                selected: _size == sz,
                onSelected: (_) => setState(() => _size = sz),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text(l10n.tr('widgetTheme'),
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ('dark', l10n.tr('themeDark')),
              ('light', l10n.tr('themeLight')),
              ('auto', l10n.tr('themeSystem')),
            ].map((pair) {
              return ChoiceChip(
                label: Text(pair.$2),
                selected: _themeMode == pair.$1,
                onSelected: (_) => setState(() => _themeMode = pair.$1),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text(l10n.tr('widgetAccent'),
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: AppColors.widgetAccentPresets.map((c) {
              final hex = AppColors.toHex(c);
              final selected = _accentHex == hex;
              return InkWell(
                onTap: () => setState(() => _accentHex = hex),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          selected ? AppColors.white : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                  child: selected
                      ? const Icon(Icons.check,
                          size: 16, color: AppColors.white)
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Builder(builder: (_) {
            final safeFormat = ExamConstants.countdownFormats
                    .contains(_countdownFormat)
                ? _countdownFormat
                : ExamConstants.countdownFormats.first;
            return DropdownButtonFormField<String>(
              key: ValueKey('wb_fmt_$safeFormat'),
              initialValue: safeFormat,
              isExpanded: true,
              decoration: InputDecoration(
                  labelText: l10n.tr('defaultCountdownFormat')),
              items: ExamConstants.countdownFormats
                  .map((f) => DropdownMenuItem(
                        value: f,
                        child: Text(l10n.countdownFormatLabel(f)),
                      ))
                  .toList(),
              onChanged: (v) =>
                  setState(() => _countdownFormat = v ?? safeFormat),
            );
          }),
          const SizedBox(height: 14),
          Text(l10n.tr('widgetLayoutStyle'),
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ExamConstants.widgetLayoutStyles.map((st) {
              return ChoiceChip(
                label: Text(l10n.widgetLayoutLabel(st)),
                selected: _layoutStyle == st,
                onSelected: (_) => setState(() => _layoutStyle = st),
              );
            }).toList(),
          ),
          if (store.exams.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(l10n.tr('widgetSelectExams'),
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: store.exams.map((ex) {
                final sel = _selectedExamIds.contains(ex.id);
                return FilterChip(
                  label: Text(ex.name, overflow: TextOverflow.ellipsis),
                  selected: sel,
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _selectedExamIds.add(ex.id);
                      } else {
                        _selectedExamIds.remove(ex.id);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ],
          const SizedBox(height: 10),
          Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.tr('showStatus')),
                  value: _showStatus,
                  onChanged: (v) => setState(() => _showStatus = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.tr('showDates')),
                  value: _showDates,
                  onChanged: (v) => setState(() => _showDates = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.tr('showRemainingDays')),
                  value: _showRemainingDays,
                  onChanged: (v) => setState(() => _showRemainingDays = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GradientActionButton(
                  label: _editingId == null
                      ? '+ ${l10n.tr('createWidget')}'
                      : l10n.tr('updateWidget'),
                  onPressed: () async {
                    final toSave = draft.copyWith(
                      id: _editingId ?? _uuid.v4(),
                    );
                    try {
                      await store.saveWidgetConfig(toSave);
                      if (!context.mounted) return;
                      setState(_resetForm);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(l10n.tr('nativeWidgetsSynced'))),
                      );
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.tr('errorGeneric'))),
                        );
                      }
                    }
                  },
                ),
              ),
              if (_editingId != null) ...[
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () => setState(_resetForm),
                  child: Text(l10n.tr('cancel')),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    final savedBoardSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${l10n.tr('savedWidgets')} (${store.widgetConfigs.length})',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        if (store.widgetConfigs.isEmpty)
          Text(l10n.tr('noData'), style: Theme.of(context).textTheme.bodySmall)
        else
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: store.widgetConfigs.map((w) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WidgetPreviewRenderer(
                    config: w,
                    allExams: store.exams,
                    top5Exams: store.top5UpcomingExams(),
                    stagesByExam: stagesByExam,
                    l10n: l10n,
                    onTapExam: widget.onOpenExam,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton.icon(
                        onPressed: () => _loadIntoEditor(w),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: Text(l10n.tr('edit')),
                      ),
                      TextButton.icon(
                        onPressed: () => store.duplicateWidgetConfig(w),
                        icon: const Icon(Icons.copy_rounded, size: 16),
                        label: Text(l10n.tr('duplicate')),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline_rounded,
                            color: context.pcDangerText, size: 18),
                        onPressed: () =>
                            _confirmDeleteWidget(store, w, l10n),
                      ),
                    ],
                  ),
                ],
              );
            }).toList(),
          ),
      ],
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 12, pad, 96),
      children: [
        ResponsiveCenterBox(
          maxWidth: 1400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              nativeGuideCard,
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 940) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: customizerCard),
                        const SizedBox(width: 20),
                        Expanded(
                          flex: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              previewSection,
                              const SizedBox(height: 22),
                              savedBoardSection,
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      previewSection,
                      const SizedBox(height: 18),
                      customizerCard,
                      const SizedBox(height: 20),
                      savedBoardSection,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
