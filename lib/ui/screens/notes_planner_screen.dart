import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/note_item.dart';
import '../../data/models/study_task.dart';
import '../../state/phasecue_store.dart';

class NotesPlannerScreen extends StatefulWidget {
  const NotesPlannerScreen({super.key});

  @override
  State<NotesPlannerScreen> createState() => _NotesPlannerScreenState();
}

class _NotesPlannerScreenState extends State<NotesPlannerScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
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
    final notes = store.notes;
    final plannerTasks = store.studyTasks
        .where((t) => t.taskType == 'daily_plan' || t.taskType == 'todo')
        .toList();
    final targetTasks = store.studyTasks
        .where((t) => t.taskType == 'goal' || t.taskType == 'revision')
        .toList();

    final completedToday = plannerTasks.where((t) => t.isCompleted).length;

    final pad = ResponsiveLayout.horizontalPadding(context);

    Widget buildNoteCard(NoteItem n) {
      final ex = n.examId != null ? store.findExamById(n.examId!) : null;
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
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      n.isPinned
                          ? Icons.push_pin_rounded
                          : Icons.push_pin_outlined,
                      color: n.isPinned ? AppColors.gold : null,
                      size: 20,
                    ),
                    onPressed: () => store.saveNote(
                      n.copyWith(
                        isPinned: !n.isPinned,
                        updatedAt: DateTime.now(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        n.title,
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit_outlined, size: 19),
                    onPressed: () => _openNoteDialog(
                      context,
                      store,
                      l10n,
                      existing: n,
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.cancelled, size: 19),
                    onPressed: () => store.deleteNote(n.id),
                  ),
                ],
              ),
              if (ex != null || n.content.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  [
                    ?ex?.name,
                    if (n.content.isNotEmpty) n.content,
                  ].join('\n'),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        ResponsiveCenterBox(
          maxWidth: 1280,
          child: TabBar(
            controller: _tabCtrl,
            isScrollable: ResponsiveLayout.isSmallPhone(context),
            tabAlignment: ResponsiveLayout.isSmallPhone(context)
                ? TabAlignment.start
                : TabAlignment.fill,
            indicatorColor: AppColors.electricViolet,
            tabs: [
              Tab(text: '${l10n.tr('notesTab')} (${notes.length})'),
              Tab(text: '${l10n.tr('plannerTab')} (${plannerTasks.length})'),
              Tab(text: '${l10n.tr('targetsTab')} (${targetTasks.length})'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              // Notes Tab
              ListView(
                padding: EdgeInsets.fromLTRB(pad, 14, pad, 96),
                children: [
                  ResponsiveCenterBox(
                    maxWidth: 1280,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            FilledButton.icon(
                              onPressed: () =>
                                  _openNoteDialog(context, store, l10n),
                              icon:
                                  const Icon(Icons.note_add_outlined, size: 18),
                              label: Text(l10n.tr('addNote')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (notes.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Text(l10n.tr('noNotesYet')),
                            ),
                          )
                        else
                          AdaptiveIntrinsicGrid(
                            columnsForWidth: (w) => w >= 860 ? 2 : 1,
                            spacing: 12,
                            runSpacing: 12,
                            children: notes.map(buildNoteCard).toList(),
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              // Study Planner Tab
              ListView(
                padding: EdgeInsets.fromLTRB(pad, 14, pad, 96),
                children: [
                  ResponsiveCenterBox(
                    maxWidth: 1280,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: context.pcSurface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                                color: AppColors.electricViolet
                                    .withValues(alpha: 0.35)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.tr('todaysPlan'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      DateFormatter.formatDate(
                                          DateTime.now(), l10n),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: AppColors.primaryGradient,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '$completedToday / ${plannerTasks.length}',
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            FilledButton.icon(
                              onPressed: () => _openTaskDialog(
                                context,
                                store,
                                l10n,
                                defaultType: 'daily_plan',
                              ),
                              icon:
                                  const Icon(Icons.add_task_rounded, size: 18),
                              label: Text(l10n.tr('addTask')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (plannerTasks.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Text(l10n.tr('noTasksYet')),
                            ),
                          )
                        else
                          AdaptiveIntrinsicGrid(
                            columnsForWidth: (w) => w >= 860 ? 2 : 1,
                            spacing: 12,
                            runSpacing: 12,
                            children: plannerTasks
                                .map((t) => _TaskCard(
                                      task: t,
                                      examName: t.examId != null
                                          ? store
                                              .findExamById(t.examId!)
                                              ?.name
                                          : null,
                                      l10n: l10n,
                                      onToggle: () => store.saveStudyTask(t
                                          .copyWith(isCompleted: !t.isCompleted)),
                                      onDelete: () =>
                                          store.deleteStudyTask(t.id),
                                    ))
                                .toList(),
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              // Targets & Revision Tab
              ListView(
                padding: EdgeInsets.fromLTRB(pad, 14, pad, 96),
                children: [
                  ResponsiveCenterBox(
                    maxWidth: 1280,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            FilledButton.icon(
                              onPressed: () => _openTaskDialog(
                                context,
                                store,
                                l10n,
                                defaultType: 'revision',
                              ),
                              icon: const Icon(Icons.flag_outlined, size: 18),
                              label: Text(l10n.tr('addTask')),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (targetTasks.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Text(l10n.tr('noTasksYet')),
                            ),
                          )
                        else
                          AdaptiveIntrinsicGrid(
                            columnsForWidth: (w) => w >= 860 ? 2 : 1,
                            spacing: 12,
                            runSpacing: 12,
                            children: targetTasks
                                .map((t) => _TaskCard(
                                      task: t,
                                      examName: t.examId != null
                                          ? store
                                              .findExamById(t.examId!)
                                              ?.name
                                          : null,
                                      l10n: l10n,
                                      onToggle: () => store.saveStudyTask(t
                                          .copyWith(isCompleted: !t.isCompleted)),
                                      onDelete: () =>
                                          store.deleteStudyTask(t.id),
                                    ))
                                .toList(),
                          ),
                      ],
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

  Future<void> _openNoteDialog(
    BuildContext context,
    PhaseCueStore store,
    AppLocalizations l10n, {
    NoteItem? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    String? examId = existing?.examId;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(existing == null ? l10n.tr('addNote') : l10n.tr('editNote')),
          content: SizedBox(
            width: ResponsiveLayout.dialogWidth(ctx, max: 440),
            child: SingleChildScrollView(
              child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(labelText: l10n.tr('noteTitle')),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: examId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.tr('relatedExam')),
                  items: [
                    DropdownMenuItem<String?>(
                        value: null, child: Text(l10n.tr('optional'))),
                    ...store.exams.map((e) => DropdownMenuItem<String?>(
                          value: e.id,
                          child: Text(e.name, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) => setDlg(() => examId = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contentCtrl,
                  maxLines: 5,
                  decoration: InputDecoration(labelText: l10n.tr('noteContent')),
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
      final now = DateTime.now();
      await store.saveNote(NoteItem(
        id: existing?.id ?? _uuid.v4(),
        examId: examId,
        title: titleCtrl.text.trim(),
        content: contentCtrl.text.trim(),
        isPinned: existing?.isPinned ?? false,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      ));
    }
  }

  Future<void> _openTaskDialog(
    BuildContext context,
    PhaseCueStore store,
    AppLocalizations l10n, {
    required String defaultType,
  }) async {
    final titleCtrl = TextEditingController();
    final topicCtrl = TextEditingController();
    final durationCtrl = TextEditingController(text: '60');
    String taskType = defaultType;
    String? examId;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(l10n.tr('addTask')),
          content: SizedBox(
            width: ResponsiveLayout.dialogWidth(ctx, max: 440),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(labelText: l10n.tr('taskTitle')),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: taskType,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.tr('taskType')),
                    items: ['daily_plan', 'goal', 'revision', 'todo']
                        .map((t) => DropdownMenuItem(
                              value: t,
                              child: Text(l10n.taskTypeLabel(t)),
                            ))
                        .toList(),
                    onChanged: (v) => setDlg(() => taskType = v ?? taskType),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String?>(
                    initialValue: examId,
                    isExpanded: true,
                    decoration:
                        InputDecoration(labelText: l10n.tr('relatedExam')),
                    items: [
                      DropdownMenuItem<String?>(
                          value: null, child: Text(l10n.tr('optional'))),
                      ...store.exams.map((e) => DropdownMenuItem<String?>(
                            value: e.id,
                            child: Text(e.name, overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) => setDlg(() => examId = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: durationCtrl,
                    keyboardType: TextInputType.number,
                    decoration:
                        InputDecoration(labelText: l10n.tr('durationMinutes')),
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
      await store.saveStudyTask(StudyTask(
        id: _uuid.v4(),
        examId: examId,
        title: titleCtrl.text.trim(),
        topic: topicCtrl.text.trim(),
        taskType: taskType,
        dueDate: DateTime.now(),
        durationMinutes: int.tryParse(durationCtrl.text.trim()) ?? 60,
        createdAt: DateTime.now(),
      ));
    }
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.examName,
    required this.l10n,
    required this.onToggle,
    required this.onDelete,
  });

  final StudyTask task;
  final String? examName;
  final AppLocalizations l10n;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.pcSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: context.pcBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: CheckboxListTile(
          value: task.isCompleted,
          onChanged: (_) => onToggle(),
          title: Text(
            task.title,
            style: TextStyle(
              decoration: task.isCompleted ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Text(
            [
              l10n.taskTypeLabel(task.taskType),
              ?examName,
              '${task.durationMinutes} min',
            ].join(' • '),
          ),
          secondary: IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppColors.cancelled, size: 19),
            onPressed: onDelete,
          ),
        ),
    );
  }
}
