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
                    child: const Icon(Icons.notifications_rounded,
                        color: AppColors.lavender),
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
                          '${exam?.name ?? ""} • ${l10n.reminderCategoryLabel(r.category)}',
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
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: AppColors.cancelled,
                    ),
                    onPressed: () => store.deleteReminder(r),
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
                          await store.notificationService.requestPermissions();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  content:
                                      Text(l10n.tr('enableNotifications'))),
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
          child: TabBar(
            controller: _tabCtrl,
            isScrollable: ResponsiveLayout.isSmallPhone(context),
            tabAlignment: ResponsiveLayout.isSmallPhone(context)
                ? TabAlignment.start
                : TabAlignment.fill,
            indicatorColor: AppColors.electricViolet,
            tabs: [
              Tab(text: '${l10n.tr('activeReminders')} (${reminders.length})'),
              Tab(
                  text:
                      '${l10n.tr('notificationHistory')} (${history.length})'),
            ],
          ),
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
                                        leading: const Icon(
                                            Icons.history_rounded,
                                            color: AppColors.gold),
                                        title: Text(h.title),
                                        subtitle: Text(
                                          '${h.body} • ${DateFormatter.formatDateTime(h.triggeredAt, l10n)}',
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

  Future<void> _openReminderDialog(
    BuildContext context,
    PhaseCueStore store,
    AppLocalizations l10n, {
    ReminderItem? existing,
  }) async {
    String examId = existing?.examId ?? store.exams.first.id;
    String category = existing?.category ?? ExamConstants.reminderCategories.first;
    int offsetDays = existing?.offsetDays ?? 7;
    bool useCustomTime = existing != null;
    DateTime scheduledAt =
        existing?.scheduledAt ?? DateTime.now().add(const Duration(days: 1));
    final titleCtrl = TextEditingController(
      text: existing?.title ?? l10n.reminderCategoryLabel(category),
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null
              ? l10n.tr('addReminder')
              : l10n.tr('editReminder')),
          content: SizedBox(
            width: ResponsiveLayout.dialogWidth(ctx, max: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: examId,
                    isExpanded: true,
                    decoration:
                        InputDecoration(labelText: l10n.tr('relatedExam')),
                    items: store.exams
                        .map((e) => DropdownMenuItem(
                              value: e.id,
                              child: Text(e.name,
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDlg(() => examId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: category,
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
                        setDlg(() {
                          category = v;
                          if (existing == null) {
                            titleCtrl.text = l10n.reminderCategoryLabel(v);
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleCtrl,
                    decoration:
                        InputDecoration(labelText: l10n.tr('reminderTitle')),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: useCustomTime ? -1 : offsetDays,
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
                      setDlg(() {
                        if (v == -1) {
                          useCustomTime = true;
                        } else {
                          useCustomTime = false;
                          offsetDays = v;
                          final ex = store.findExamById(examId);
                          final base = (category.contains('application')
                                  ? ex?.appLastDate
                                  : ex?.examDate) ??
                              DateTime.now().add(Duration(days: v + 1));
                          final computed = base.subtract(Duration(days: v));
                          scheduledAt = DateTime(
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
                    subtitle:
                        Text(DateFormatter.formatDateTime(scheduledAt, l10n)),
                    trailing: const Icon(Icons.schedule_rounded),
                    onTap: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: scheduledAt,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2040),
                      );
                      if (d == null || !ctx.mounted) return;
                      final t = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(scheduledAt),
                      );
                      setDlg(() {
                        useCustomTime = true;
                        scheduledAt = DateTime(
                          d.year,
                          d.month,
                          d.day,
                          t?.hour ?? 9,
                          t?.minute ?? 0,
                        );
                      });
                    },
                  ),
                  TextField(
                    controller: notesCtrl,
                    decoration:
                        InputDecoration(labelText: l10n.tr('personalNotes')),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.tr('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.tr('save')),
            ),
          ],
        ),
      ),
    );

    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await store.saveReminder(ReminderItem(
        id: existing?.id ?? _uuid.v4(),
        examId: examId,
        title: titleCtrl.text.trim(),
        category: category,
        scheduledAt: scheduledAt,
        offsetDays: useCustomTime ? 0 : offsetDays,
        isEnabled: existing?.isEnabled ?? true,
        notes: notesCtrl.text.trim(),
        notificationId: existing?.notificationId ?? 0,
        createdAt: existing?.createdAt ?? DateTime.now(),
      ));
    }
  }
}
