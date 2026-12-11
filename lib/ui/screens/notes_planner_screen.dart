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
                    tooltip: l10n.tr('pinNote'),
                    icon: Icon(
                      n.isPinned
                          ? Icons.push_pin_rounded
                          : Icons.push_pin_outlined,
                      color: n.isPinned ? context.pcGoldText : null,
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
                    icon: Icon(Icons.delete_outline_rounded,
                        color: context.pcDangerText, size: 19),
                    onPressed: () => _confirmDelete(
                      context,
                      l10n,
                      () => store.deleteNote(n.id),
                    ),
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
          child: Builder(builder: (ctx) {
            final compactTabs = MediaQuery.sizeOf(ctx).width < 520;
            return TabBar(
              controller: _tabCtrl,
              isScrollable: compactTabs,
              tabAlignment:
                  compactTabs ? TabAlignment.start : TabAlignment.fill,
              indicatorColor: context.pcPrimary,
              tabs: [
                Tab(text: '${l10n.tr('notesTab')} (${notes.length})'),
                Tab(text: '${l10n.tr('plannerTab')} (${plannerTasks.length})'),
                Tab(text: '${l10n.tr('targetsTab')} (${targetTasks.length})'),
              ],
            );
          }),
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
                                      onDelete: () => _confirmDelete(
                                        context,
                                        l10n,
                                        () => store.deleteStudyTask(t.id),
                                      ),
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
                                      onDelete: () => _confirmDelete(
                                        context,
                                        l10n,
                                        () => store.deleteStudyTask(t.id),
                                      ),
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

  Future<void> _confirmDelete(
    BuildContext context,
    AppLocalizations l10n,
    Future<void> Function() action,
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
      await action();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    }
  }

  Future<void> _openNoteDialog(
    BuildContext context,
    PhaseCueStore store,
    AppLocalizations l10n, {
    NoteItem? existing,
  }) async {
    final result = await showDialog<({String title, String content, String? examId})>(
      context: context,
      builder: (_) => _NoteEditorDialog(
        l10n: l10n,
        exams: store.exams,
        existing: existing,
      ),
    );
    if (result == null) return;
    try {
      final now = DateTime.now();
      await store.saveNote(NoteItem(
        id: existing?.id ?? _uuid.v4(),
        examId: result.examId,
        title: result.title,
        content: result.content,
        isPinned: existing?.isPinned ?? false,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      ));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    }
  }

  Future<void> _openTaskDialog(
    BuildContext context,
    PhaseCueStore store,
    AppLocalizations l10n, {
    required String defaultType,
  }) async {
    final result = await showDialog<
        ({
          String title,
          String topic,
          String taskType,
          String? examId,
          int durationMinutes,
        })>(
      context: context,
      builder: (_) => _TaskEditorDialog(
        l10n: l10n,
        exams: store.exams,
        defaultType: defaultType,
      ),
    );
    if (result == null) return;
    try {
      await store.saveStudyTask(StudyTask(
        id: _uuid.v4(),
        examId: result.examId,
        title: result.title,
        topic: result.topic,
        taskType: result.taskType,
        dueDate: DateTime.now(),
        durationMinutes: result.durationMinutes,
        createdAt: DateTime.now(),
      ));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    }
  }
}

class _NoteEditorDialog extends StatefulWidget {
  const _NoteEditorDialog({
    required this.l10n,
    required this.exams,
    this.existing,
  });

  final AppLocalizations l10n;
  final List<dynamic> exams;
  final NoteItem? existing;

  @override
  State<_NoteEditorDialog> createState() => _NoteEditorDialogState();
}

class _NoteEditorDialogState extends State<_NoteEditorDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _contentCtrl;
  String? _examId;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _contentCtrl = TextEditingController(text: widget.existing?.content ?? '');
    final existingExamId = widget.existing?.examId;
    _examId = widget.exams.any((e) => e.id == existingExamId)
        ? existingExamId
        : null;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(
          widget.existing == null ? l10n.tr('addNote') : l10n.tr('editNote')),
      content: SizedBox(
        width: ResponsiveLayout.dialogWidth(context, max: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: l10n.tr('noteTitle'),
                  errorText: _titleError,
                ),
                onChanged: (_) {
                  if (_titleError != null) setState(() => _titleError = null);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                key: ValueKey('note_exam_${_examId ?? ''}'),
                initialValue: _examId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.tr('relatedExam')),
                items: [
                  DropdownMenuItem<String?>(
                      value: null, child: Text(l10n.tr('optional'))),
                  ...widget.exams.map((e) => DropdownMenuItem<String?>(
                        value: e.id as String,
                        child: Text(e.name as String,
                            overflow: TextOverflow.ellipsis),
                      )),
                ],
                onChanged: (v) => setState(() => _examId = v),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _contentCtrl,
                maxLines: 5,
                decoration: InputDecoration(labelText: l10n.tr('noteContent')),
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
            Navigator.pop(context, (
              title: title,
              content: _contentCtrl.text.trim(),
              examId: _examId,
            ));
          },
          child: Text(l10n.tr('save')),
        ),
      ],
    );
  }
}

class _TaskEditorDialog extends StatefulWidget {
  const _TaskEditorDialog({
    required this.l10n,
    required this.exams,
    required this.defaultType,
  });

  final AppLocalizations l10n;
  final List<dynamic> exams;
  final String defaultType;

  @override
  State<_TaskEditorDialog> createState() => _TaskEditorDialogState();
}

class _TaskEditorDialogState extends State<_TaskEditorDialog> {
  final _titleCtrl = TextEditingController();
  final _topicCtrl = TextEditingController();
  final _durationCtrl = TextEditingController(text: '60');
  late String _taskType;
  String? _examId;
  String? _titleError;
  String? _durationError;

  @override
  void initState() {
    super.initState();
    _taskType = widget.defaultType;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _topicCtrl.dispose();
    _durationCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.tr('addTask')),
      content: SizedBox(
        width: ResponsiveLayout.dialogWidth(context, max: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: l10n.tr('taskTitle'),
                  errorText: _titleError,
                ),
                onChanged: (_) {
                  if (_titleError != null) setState(() => _titleError = null);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _topicCtrl,
                decoration: InputDecoration(labelText: l10n.tr('taskTopic')),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                key: ValueKey('task_type_$_taskType'),
                initialValue: _taskType,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.tr('taskType')),
                items: ['daily_plan', 'goal', 'revision', 'todo']
                    .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(l10n.taskTypeLabel(t)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _taskType = v ?? _taskType),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                key: ValueKey('task_exam_${_examId ?? ''}'),
                initialValue: _examId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.tr('relatedExam')),
                items: [
                  DropdownMenuItem<String?>(
                      value: null, child: Text(l10n.tr('optional'))),
                  ...widget.exams.map((e) => DropdownMenuItem<String?>(
                        value: e.id as String,
                        child: Text(e.name as String,
                            overflow: TextOverflow.ellipsis),
                      )),
                ],
                onChanged: (v) => setState(() => _examId = v),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _durationCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.tr('durationMinutes'),
                  errorText: _durationError,
                ),
                onChanged: (_) {
                  if (_durationError != null) {
                    setState(() => _durationError = null);
                  }
                },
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
            final duration = int.tryParse(_durationCtrl.text.trim());
            final titleInvalid = title.isEmpty;
            final durInvalid = duration == null || duration <= 0;
            if (titleInvalid || durInvalid) {
              setState(() {
                _titleError = titleInvalid ? l10n.tr('titleRequired') : null;
                _durationError = durInvalid ? l10n.tr('durationInvalid') : null;
              });
              return;
            }
            Navigator.pop(context, (
              title: title,
              topic: _topicCtrl.text.trim(),
              taskType: _taskType,
              examId: _examId,
              durationMinutes: duration,
            ));
          },
          child: Text(l10n.tr('save')),
        ),
      ],
    );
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
              if (task.topic.isNotEmpty) task.topic,
              ?examName,
              '${task.durationMinutes} ${l10n.tr('unitMin')}',
            ].join(' • '),
          ),
          secondary: IconButton(
            icon: Icon(Icons.delete_outline_rounded,
                color: context.pcDangerText, size: 19),
            onPressed: onDelete,
          ),
        ),
    );
  }
}
