import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/exam_constants.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/reminder_item.dart';
import '../../state/phasecue_store.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final reminders = store.reminders;
    final history = store.notificationHistory;

    final pad = ResponsiveLayout.horizontalPadding(context);

    Widget buildReminderCard(ReminderItem r) {
      final exam = store.findExamById(r.examId);
      return Material(
        color: context.pcSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: context.pcBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor:
                        AppColors.royalPurple.withValues(alpha: 0.22),
                    child: Icon(Icons.notifications_rounded,
                        color: context.pcAccentText),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          exam == null
                              ? l10n.reminderCategoryLabel(r.category)
                              : '${exam.name} • ${l10n.reminderCategoryLabel(r.category)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          DateFormatter.formatDateTime(r.scheduledAt, l10n),
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: context.pcAccentText),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: r.isEnabled,
                    onChanged: (v) => store.saveReminder(
                      r.copyWith(isEnabled: v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    onPressed: () =>
                        _openReminderDialog(context, store, l10n, existing: r),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: context.pcDangerText,
                    ),
                    onPressed: () => _confirmDelete(context, store, r, l10n),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(pad, 12, pad, 8),
          child: ResponsiveCenterBox(
            maxWidth: 1200,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.pcSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: context.pcBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tr('notificationPermissionInfo'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (store.isLinuxNotificationLimited) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: context.pcGoldText.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: context.pcGoldText,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.tr('linuxSchedulingNotice'),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: context.pcGoldText),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: store.exams.isEmpty
                            ? null
                            : () => _openReminderDialog(context, store, l10n),
                        icon: const Icon(Icons.add_alert_rounded, size: 18),
                        label: Text(l10n.tr('addReminder')),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final granted = await store.notificationService
                              .requestPermissions();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.tr(granted
                                    ? 'enableNotifications'
                                    : 'permissionDenied')),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.notifications_active_outlined,
                            size: 18),
                        label: Text(l10n.tr('enableNotifications')),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => store.sendTestNotification(),
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: Text(l10n.tr('testNotification')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        ResponsiveCenterBox(
          maxWidth: 1200,
          child: Builder(builder: (ctx) {
            final compactTabs = MediaQuery.sizeOf(ctx).width < 520;
            return TabBar(
              controller: _tabCtrl,
              isScrollable: compactTabs,
              tabAlignment:
                  compactTabs ? TabAlignment.start : TabAlignment.fill,
              indicatorColor: context.pcPrimary,
              tabs: [
                Tab(text: '${l10n.tr('activeReminders')} (${reminders.length})'),
                Tab(
                    text:
                        '${l10n.tr('notificationHistory')} (${history.length})'),
              ],
            );
          }),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              reminders.isEmpty
                  ? Center(child: Text(l10n.tr('noRemindersYet')))
                  : ListView(
                      padding: EdgeInsets.fromLTRB(pad, 12, pad, 96),
                      children: [
                        ResponsiveCenterBox(
                          maxWidth: 1200,
                          child: AdaptiveIntrinsicGrid(
                            columnsForWidth: (w) => w >= 860 ? 2 : 1,
                            spacing: 12,
                            runSpacing: 12,
                            children: reminders.map(buildReminderCard).toList(),
                          ),
                        ),
                      ],
                    ),
              history.isEmpty
                  ? Center(child: Text(l10n.tr('noHistoryYet')))
                  : ListView(
                      padding: EdgeInsets.fromLTRB(pad, 12, pad, 96),
                      children: [
                        ResponsiveCenterBox(
                          maxWidth: 1200,
                          child: AdaptiveIntrinsicGrid(
                            columnsForWidth: (w) => w >= 860 ? 2 : 1,
                            spacing: 10,
                            runSpacing: 10,
                            children: history
                                .map((h) => Material(
                                      color: context.pcSurface,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side:
                                            BorderSide(color: context.pcBorder),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: ListTile(
                                        leading: Icon(
                                            Icons.history_rounded,
                                            color: context.pcGoldText),
                                        title: Text(h.title),
                                        subtitle: Text(
                                          '${h.body} • ${DateFormatter.formatDateTime(h.triggeredAt, l10n)}',
                                        ),
                                        trailing: _HistoryStatusBadge(
                                          status: h.status,
                                          l10n: l10n,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ),
                      ],
                    ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    PhaseCueStore store,
    ReminderItem r,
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
      await store.deleteReminder(r);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    }
  }

  Future<void> _openReminderDialog(
    BuildContext context,
    PhaseCueStore store,
    AppLocalizations l10n, {
    ReminderItem? existing,
  }) async {
    final result = await showDialog<ReminderItem>(
      context: context,
      builder: (_) => _ReminderEditorDialog(
        store: store,
        l10n: l10n,
        uuid: _uuid,
        existing: existing,
      ),
    );
    if (result == null) return;
    try {
      await store.saveReminder(result);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    }
  }
}

class _ReminderEditorDialog extends StatefulWidget {
  const _ReminderEditorDialog({
    required this.store,
    required this.l10n,
    required this.uuid,
    this.existing,
  });

  final PhaseCueStore store;
  final AppLocalizations l10n;
  final Uuid uuid;
  final ReminderItem? existing;

  @override
  State<_ReminderEditorDialog> createState() => _ReminderEditorDialogState();
}

class _ReminderEditorDialogState extends State<_ReminderEditorDialog> {
  late String _examId;
  late String _category;
  late int _offsetDays;
  late bool _useCustomTime;
  late DateTime _scheduledAt;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _notesCtrl;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final exams = widget.store.exams;
    final existingExamId = existing?.examId;
    _examId = (existingExamId != null && exams.any((e) => e.id == existingExamId))
        ? existingExamId
        : (exams.isNotEmpty ? exams.first.id : '');
    final existingCat = existing?.category;
    _category = (existingCat != null &&
            ExamConstants.reminderCategories.contains(existingCat))
        ? existingCat
        : ExamConstants.reminderCategories.first;
    _offsetDays = existing?.offsetDays ?? 7;
    _useCustomTime = existing != null ||
        !ExamConstants.reminderOffsetDaysPresets.contains(_offsetDays);
    _scheduledAt =
        existing?.scheduledAt ?? DateTime.now().add(const Duration(days: 1));
    _titleCtrl = TextEditingController(
      text: existing?.title ?? widget.l10n.reminderCategoryLabel(_category),
    );
    _notesCtrl = TextEditingController(text: existing?.notes ?? '');
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final store = widget.store;
    final isPastTime = _scheduledAt.isBefore(DateTime.now());
    final hasExams = store.exams.isNotEmpty;

    return AlertDialog(
      title: Text(widget.existing == null
          ? l10n.tr('addReminder')
          : l10n.tr('editReminder')),
      content: SizedBox(
        width: ResponsiveLayout.dialogWidth(context, max: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasExams) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey('rem_exam_$_examId'),
                  initialValue: _examId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.tr('relatedExam')),
                  items: store.exams
                      .map((e) => DropdownMenuItem(
                            value: e.id,
                            child: Text(e.name, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _examId = v);
                  },
                ),
                const SizedBox(height: 10),
              ],
              DropdownButtonFormField<String>(
                key: ValueKey('rem_cat_$_category'),
                initialValue: _category,
                isExpanded: true,
                decoration:
                    InputDecoration(labelText: l10n.tr('reminderCategory')),
                items: ExamConstants.reminderCategories
                    .map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(l10n.reminderCategoryLabel(c)),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      _category = v;
                      if (widget.existing == null) {
                        _titleCtrl.text = l10n.reminderCategoryLabel(v);
                      }
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: l10n.tr('reminderTitle'),
                  errorText: _titleError,
                ),
                onChanged: (_) {
                  if (_titleError != null) setState(() => _titleError = null);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                key: ValueKey('rem_timing_${_useCustomTime ? -1 : _offsetDays}'),
                initialValue: _useCustomTime ? -1 : _offsetDays,
                isExpanded: true,
                decoration:
                    InputDecoration(labelText: l10n.tr('reminderTiming')),
                items: [
                  ...ExamConstants.reminderOffsetDaysPresets.map((d) =>
                      DropdownMenuItem(
                        value: d,
                        child: Text(d == 0
                            ? l10n.tr('onSameDay')
                            : '$d ${d == 1 ? l10n.tr('dayBefore') : l10n.tr('daysBefore')}'),
                      )),
                  DropdownMenuItem(
                    value: -1,
                    child: Text(l10n.tr('customDateTime')),
                  ),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    if (v == -1) {
                      _useCustomTime = true;
                    } else {
                      _useCustomTime = false;
                      _offsetDays = v;
                      final ex = store.findExamById(_examId);
                      final base = (_category.contains('application')
                              ? ex?.appLastDate
                              : ex?.examDate) ??
                          DateTime.now().add(Duration(days: v + 1));
                      final computed = base.subtract(Duration(days: v));
                      _scheduledAt = DateTime(
                        computed.year,
                        computed.month,
                        computed.day,
                        9,
                        0,
                      );
                    }
                  });
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tr('customDateTime')),
                subtitle: Text(DateFormatter.formatDateTime(_scheduledAt, l10n)),
                trailing: const Icon(Icons.schedule_rounded),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _scheduledAt,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2040),
                  );
                  if (d == null || !context.mounted) return;
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(_scheduledAt),
                  );
                  if (!context.mounted) return;
                  setState(() {
                    _useCustomTime = true;
                    _scheduledAt = DateTime(
                      d.year,
                      d.month,
                      d.day,
                      t?.hour ?? 9,
                      t?.minute ?? 0,
                    );
                  });
                },
              ),
              if (isPastTime) ...[
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border:
                        Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          size: 18, color: context.pcGoldText),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.tr('pastDateWarning'),
                          style: TextStyle(
                            fontSize: 12,
                            color: context.pcGoldText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              TextField(
                controller: _notesCtrl,
                decoration: InputDecoration(labelText: l10n.tr('personalNotes')),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.tr('cancel')),
        ),
        FilledButton(
          onPressed: () {
            final title = _titleCtrl.text.trim();
            if (title.isEmpty) {
              setState(() => _titleError = l10n.tr('titleRequired'));
              return;
            }
            Navigator.pop(
              context,
              ReminderItem(
                id: widget.existing?.id ?? widget.uuid.v4(),
                examId: _examId,
                title: title,
                category: _category,
                scheduledAt: _scheduledAt,
                offsetDays: _useCustomTime ? 0 : _offsetDays,
                isEnabled: widget.existing?.isEnabled ?? true,
                notes: _notesCtrl.text.trim(),
                notificationId: widget.existing?.notificationId ?? 0,
                createdAt: widget.existing?.createdAt ?? DateTime.now(),
              ),
            );
          },
          child: Text(l10n.tr('save')),
        ),
      ],
    );
  }
}

class _HistoryStatusBadge extends StatelessWidget {
  const _HistoryStatusBadge({
    required this.status,
    required this.l10n,
  });

  final String status;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final (String key, Color color) = switch (status) {
      'delivered' => ('notifStatusDelivered', context.pcSuccessText),
      'inAppOnly' => ('notifStatusInAppOnly', context.pcGoldText),
      'failed' => ('notifStatusFailed', context.pcDangerText),
      _ => ('notifStatusScheduled', context.pcAccentText),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        l10n.tr(key),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
