import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/calendar_event.dart';
import '../../state/phasecue_store.dart';

class _ResolvedEvent {
  const _ResolvedEvent({
    required this.id,
    required this.title,
    required this.eventType,
    required this.date,
    required this.color,
    this.time = '',
    this.examId,
    this.examName = '',
    this.customEvent,
  });

  final String id;
  final String title;
  final String eventType;
  final DateTime date;
  final Color color;
  final String time;
  final String? examId;
  final String examName;
  final CalendarEvent? customEvent;
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.onOpenExamId,
  });

  final void Function(String examId) onOpenExamId;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _uuid = const Uuid();
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate =
      DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  String _viewMode = 'monthly'; // monthly, weekly, agenda, upcoming
  String _filterExamId = '';
  String _filterEventType = '';

  List<_ResolvedEvent> _collectEvents(
    PhaseCueStore store,
    AppLocalizations l10n, {
    required String examFilterId,
  }) {
    final list = <_ResolvedEvent>[];

    final activeExams = store.activeExams;
    final activeById = {for (final e in activeExams) e.id: e};

    for (final exam in activeExams) {
      if (examFilterId.isNotEmpty && exam.id != examFilterId) continue;

      if (exam.appStartDate != null) {
        list.add(_ResolvedEvent(
          id: 'app_start_${exam.id}',
          title: '${exam.name} — ${l10n.tr('appStartDate')}',
          eventType: 'application',
          date: _dateOnly(exam.appStartDate!),
          color: AppColors.eventApplication,
          examId: exam.id,
          examName: exam.name,
        ));
      }
      if (exam.appLastDate != null) {
        list.add(_ResolvedEvent(
          id: 'app_last_${exam.id}',
          title: '${exam.name} — ${l10n.tr('appLastDate')}',
          eventType: 'application',
          date: _dateOnly(exam.appLastDate!),
          color: AppColors.eventApplication,
          examId: exam.id,
          examName: exam.name,
        ));
      }
      if (exam.examDate != null) {
        list.add(_ResolvedEvent(
          id: 'exam_date_${exam.id}',
          title: exam.name,
          eventType: 'exam',
          date: _dateOnly(exam.examDate!),
          time: exam.examTime,
          color: AppColors.eventExam,
          examId: exam.id,
          examName: exam.name,
        ));
      }
    }

    for (final st in store.stages) {
      if (st.stageDate == null) continue;
      final exam = activeById[st.examId];
      if (exam == null) continue;
      if (examFilterId.isNotEmpty && st.examId != examFilterId) continue;
      final lower = st.title.toLowerCase();
      String type = 'stage';
      Color color = AppColors.eventStage;
      if (lower.contains('admit') || st.title.contains('प्रवेश')) {
        type = 'admitCard';
        color = AppColors.eventAdmitCard;
      } else if (lower.contains('result') ||
          lower.contains('merit') ||
          st.title.contains('परिणाम') ||
          st.title.contains('मेरिट')) {
        type = 'result';
        color = AppColors.eventResult;
      } else if (lower.contains('application') || st.title.contains('आवेदन')) {
        type = 'application';
        color = AppColors.eventApplication;
      }
      list.add(_ResolvedEvent(
        id: 'stage_${st.id}',
        title: '${exam.name} — ${st.title}',
        eventType: type,
        date: _dateOnly(st.stageDate!),
        time: st.stageTime,
        color: color,
        examId: st.examId,
        examName: exam.name,
      ));
    }

    for (final ev in store.calendarEvents) {
      if (ev.examId != null && !activeById.containsKey(ev.examId)) continue;
      if (examFilterId.isNotEmpty && ev.examId != examFilterId) continue;
      final exam = ev.examId != null ? activeById[ev.examId!] : null;
      list.add(_ResolvedEvent(
        id: ev.id,
        title: ev.title,
        eventType: ev.eventType,
        date: _dateOnly(ev.eventDate),
        time: ev.eventTime,
        color: AppColors.fromHex(ev.colorHex, fallback: AppColors.eventCustom),
        examId: ev.examId,
        examName: exam?.name ?? '',
        customEvent: ev,
      ));
    }

    return list.where((e) {
      if (_filterEventType.isNotEmpty && e.eventType != _filterEventType) {
        return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final effectiveFilterExamId =
        store.activeExams.any((e) => e.id == _filterExamId)
            ? _filterExamId
            : '';
    final allEvents = _collectEvents(
      store,
      l10n,
      examFilterId: effectiveFilterExamId,
    );

    final eventsByDay = <DateTime, List<_ResolvedEvent>>{};
    for (final ev in allEvents) {
      eventsByDay.putIfAbsent(ev.date, () => []).add(ev);
    }

    final selectedEvents = eventsByDay[_selectedDate] ?? const [];

    final pad = ResponsiveLayout.horizontalPadding(context);

    Widget buildCalendarCard() {
      return Container(
        padding: EdgeInsets.all(ResponsiveLayout.isSmallPhone(context) ? 10 : 14),
        decoration: BoxDecoration(
          color: context.pcSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: context.pcBorder),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () {
                    setState(() {
                      if (_viewMode == 'weekly') {
                        _selectedDate =
                            _selectedDate.subtract(const Duration(days: 7));
                        _focusedMonth = DateTime(
                            _selectedDate.year, _selectedDate.month);
                      } else {
                        _focusedMonth = DateTime(
                            _focusedMonth.year, _focusedMonth.month - 1);
                      }
                    });
                  },
                ),
                Flexible(
                  child: Text(
                    DateFormatter.formatMonthYear(_focusedMonth, l10n),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () {
                    setState(() {
                      if (_viewMode == 'weekly') {
                        _selectedDate =
                            _selectedDate.add(const Duration(days: 7));
                        _focusedMonth = DateTime(
                            _selectedDate.year, _selectedDate.month);
                      } else {
                        _focusedMonth = DateTime(
                            _focusedMonth.year, _focusedMonth.month + 1);
                      }
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: l10n.weekdayShortNames
                  .map((w) => Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              w,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: context.pcTextSecondary,
                              ),
                            ),
                          ),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 8),
            if (_viewMode == 'monthly')
              _buildMonthlyGrid(eventsByDay)
            else
              _buildWeeklyStrip(eventsByDay),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _LegendDot(AppColors.eventExam, l10n.eventTypeLabel('exam')),
                _LegendDot(AppColors.eventApplication,
                    l10n.eventTypeLabel('application')),
                _LegendDot(AppColors.eventAdmitCard,
                    l10n.eventTypeLabel('admitCard')),
                _LegendDot(AppColors.eventResult, l10n.eventTypeLabel('result')),
                _LegendDot(AppColors.eventStage, l10n.eventTypeLabel('stage')),
                _LegendDot(AppColors.eventCustom, l10n.eventTypeLabel('custom')),
              ],
            ),
          ],
        ),
      );
    }

    Widget buildSelectedEventsCard() {
      return Material(
        color: context.pcSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: context.pcBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${l10n.tr('eventsOnDate')} ${DateFormatter.formatDate(_selectedDate, l10n)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (selectedEvents.isEmpty)
                Text(l10n.tr('noEventsOnDay'),
                    style: Theme.of(context).textTheme.bodySmall)
              else
                ...selectedEvents.map((ev) => _buildEventTile(ev, store, l10n)),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 12, pad, 96),
      children: [
        ResponsiveCenterBox(
          maxWidth: 1360,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // View mode switcher & filters
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ('monthly', l10n.tr('monthlyView')),
                      ('weekly', l10n.tr('weeklyView')),
                      ('agenda', l10n.tr('agendaView')),
                      ('upcoming', l10n.tr('upcomingEventsView')),
                    ].map((pair) {
                      return ChoiceChip(
                        label: Text(pair.$2),
                        selected: _viewMode == pair.$1,
                        onSelected: (_) => setState(() {
                          _viewMode = pair.$1;
                          if (_viewMode == 'monthly' || _viewMode == 'weekly') {
                            _focusedMonth = DateTime(
                                _selectedDate.year, _selectedDate.month);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  FilledButton.icon(
                    onPressed: () =>
                        _addCustomEventDialog(context, store, l10n),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.tr('addCustomEvent')),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ResponsiveFieldPair(
                breakpoint: 460,
                spacing: 10,
                first: DropdownButtonFormField<String>(
                  key: ValueKey('cal_exam_filter_$effectiveFilterExamId'),
                  initialValue: effectiveFilterExamId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.tr('relatedExam'),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  items: [
                    DropdownMenuItem(value: '', child: Text(l10n.tr('all'))),
                    ...store.activeExams.map((e) => DropdownMenuItem(
                          value: e.id,
                          child: Text(e.name, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) => setState(() => _filterExamId = v ?? ''),
                ),
                second: DropdownButtonFormField<String>(
                  initialValue: _filterEventType,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: l10n.tr('eventType'),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  items: [
                    DropdownMenuItem(value: '', child: Text(l10n.tr('all'))),
                    ...[
                      'exam',
                      'application',
                      'admitCard',
                      'result',
                      'stage',
                      'custom'
                    ].map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(l10n.eventTypeLabel(t)),
                        )),
                  ],
                  onChanged: (v) =>
                      setState(() => _filterEventType = v ?? ''),
                ),
              ),
              const SizedBox(height: 14),

              if (_viewMode == 'monthly' || _viewMode == 'weekly')
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 880) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 7, child: buildCalendarCard()),
                          const SizedBox(width: 16),
                          Expanded(flex: 5, child: buildSelectedEventsCard()),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        buildCalendarCard(),
                        const SizedBox(height: 16),
                        buildSelectedEventsCard(),
                      ],
                    );
                  },
                )
              else
                // Agenda or Upcoming list view
                Material(
                  color: context.pcSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: context.pcBorder),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _viewMode == 'upcoming'
                              ? l10n.tr('upcomingEventsView')
                              : l10n.tr('agendaView'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        ...(() {
                          final today = _dateOnly(DateTime.now());
                          final items = _viewMode == 'upcoming'
                              ? allEvents
                                  .where((e) => !e.date.isBefore(today))
                                  .toList()
                              : allEvents;
                          if (items.isEmpty) {
                            return [
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                child: Text(l10n.tr('noData')),
                              )
                            ];
                          }
                          return items
                              .map((ev) => _buildEventTile(ev, store, l10n,
                                  showDate: true))
                              .toList();
                        })(),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMonthlyGrid(Map<DateTime, List<_ResolvedEvent>> eventsByDay) {
    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leadingEmpty = firstDay.weekday % 7;
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cellWidth = constraints.maxWidth / 7;
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final minH = (44.0 * textScale).clamp(44.0, 66.0);
        final desiredHeight = ResponsiveLayout.isShortLandscape(context)
            ? 42.0
            : (cellWidth * 1.05).clamp(minH, 68.0);
        final ratio = (cellWidth / desiredHeight).clamp(0.65, 2.0);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: ratio,
          ),
          itemCount: totalCells,
          itemBuilder: (_, index) {
            final dayNum = index - leadingEmpty + 1;
            if (dayNum < 1 || dayNum > daysInMonth) {
              return const SizedBox.shrink();
            }
            final date =
                DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
            return _buildDayCell(date, eventsByDay[date] ?? const []);
          },
        );
      },
    );
  }

  Widget _buildWeeklyStrip(Map<DateTime, List<_ResolvedEvent>> eventsByDay) {
    final startOffset = _selectedDate.weekday % 7;
    final startOfWeek = _selectedDate.subtract(Duration(days: startOffset));
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final stripHeight = (54.0 * textScale).clamp(54.0, 72.0);
    return Row(
      children: List.generate(7, (i) {
        final d = startOfWeek.add(Duration(days: i));
        return Expanded(
          child: SizedBox(
            height: stripHeight,
            child: _buildDayCell(d, eventsByDay[d] ?? const []),
          ),
        );
      }),
    );
  }

  Widget _buildDayCell(DateTime date, List<_ResolvedEvent> events) {
    final isSelected = date == _selectedDate;
    final isToday = date == _dateOnly(DateTime.now());
    return InkWell(
      onTap: () => setState(() => _selectedDate = date),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          gradient: isSelected ? AppColors.primaryGradient : null,
          color: isSelected
              ? null
              : (isToday ? AppColors.royalPurple.withValues(alpha: 0.16) : null),
          borderRadius: BorderRadius.circular(12),
          border: isToday && !isSelected
              ? Border.all(color: AppColors.electricViolet)
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: TextStyle(
                    fontWeight:
                        isSelected || isToday ? FontWeight.w800 : FontWeight.w500,
                    color: isSelected ? AppColors.white : context.pcTextPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                if (events.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: events
                        .take(3)
                        .map((e) => Container(
                              width: 5.5,
                              height: 5.5,
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.gold : e.color,
                                shape: BoxShape.circle,
                              ),
                            ))
                        .toList(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEventTile(
    _ResolvedEvent ev,
    PhaseCueStore store,
    AppLocalizations l10n, {
    bool showDate = false,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: ev.color, shape: BoxShape.circle),
      ),
      title: Text(ev.title),
      subtitle: Text(
        [
          l10n.eventTypeLabel(ev.eventType),
          if (showDate) DateFormatter.formatDate(ev.date, l10n),
          if (ev.time.isNotEmpty) ev.time,
        ].join(' • '),
      ),
      trailing: ev.customEvent != null
          ? IconButton(
              icon: Icon(Icons.delete_outline_rounded,
                  color: context.pcDangerText, size: 19),
              onPressed: () => _confirmDeleteEvent(
                context,
                store,
                ev.customEvent!.id,
                l10n,
              ),
            )
          : (ev.examId != null
              ? const Icon(Icons.chevron_right_rounded)
              : null),
      onTap: ev.examId != null ? () => widget.onOpenExamId(ev.examId!) : null,
    );
  }

  Future<void> _confirmDeleteEvent(
    BuildContext context,
    PhaseCueStore store,
    String id,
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
      await store.deleteCalendarEvent(id);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    }
  }

  Future<void> _addCustomEventDialog(
    BuildContext context,
    PhaseCueStore store,
    AppLocalizations l10n,
  ) async {
    final event = await showDialog<CalendarEvent>(
      context: context,
      builder: (_) => _AddCalendarEventDialog(
        l10n: l10n,
        exams: store.activeExams,
        initialDate: _selectedDate,
        uuid: _uuid,
        colorForEventType: _colorForEventType,
      ),
    );
    if (event == null) return;
    try {
      await store.saveCalendarEvent(event);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    }
  }

  Color _colorForEventType(String t) {
    switch (t) {
      case 'exam':
        return AppColors.eventExam;
      case 'application':
        return AppColors.eventApplication;
      case 'admitCard':
        return AppColors.eventAdmitCard;
      case 'result':
        return AppColors.eventResult;
      case 'stage':
        return AppColors.eventStage;
      default:
        return AppColors.eventCustom;
    }
  }
}

class _AddCalendarEventDialog extends StatefulWidget {
  const _AddCalendarEventDialog({
    required this.l10n,
    required this.exams,
    required this.initialDate,
    required this.uuid,
    required this.colorForEventType,
  });

  final AppLocalizations l10n;
  final List<dynamic> exams;
  final DateTime initialDate;
  final Uuid uuid;
  final Color Function(String) colorForEventType;

  @override
  State<_AddCalendarEventDialog> createState() =>
      _AddCalendarEventDialogState();
}

class _AddCalendarEventDialogState extends State<_AddCalendarEventDialog> {
  final _titleCtrl = TextEditingController();
  final _timeCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  late DateTime _date;
  String? _examId;
  String _eventType = 'custom';
  String? _titleError;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _timeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.tr('addCustomEvent')),
      content: SizedBox(
        width: ResponsiveLayout.dialogWidth(context, max: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: l10n.tr('eventTitle'),
                  errorText: _titleError,
                ),
                onChanged: (_) {
                  if (_titleError != null) setState(() => _titleError = null);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                key: ValueKey('cal_evt_type_$_eventType'),
                initialValue: _eventType,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.tr('eventType')),
                items: [
                  'exam',
                  'application',
                  'admitCard',
                  'result',
                  'stage',
                  'custom',
                ]
                    .map((t) => DropdownMenuItem(
                          value: t,
                          child: Text(l10n.eventTypeLabel(t)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _eventType = v ?? 'custom'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                key: ValueKey('cal_evt_exam_${_examId ?? ''}'),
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
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tr('pickDate')),
                subtitle: Text(DateFormatter.formatDate(_date, l10n)),
                trailing: const Icon(Icons.calendar_month_rounded),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2015),
                    lastDate: DateTime(2040),
                  );
                  if (picked != null && mounted) {
                    setState(() => _date = picked);
                  }
                },
              ),
              TextField(
                controller: _timeCtrl,
                decoration: InputDecoration(labelText: l10n.tr('examTime')),
              ),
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
              CalendarEvent(
                id: widget.uuid.v4(),
                examId: _examId,
                title: title,
                eventType: _eventType,
                eventDate: _date,
                eventTime: _timeCtrl.text.trim(),
                colorHex: AppColors.toHex(widget.colorForEventType(_eventType)),
                notes: _notesCtrl.text.trim(),
                createdAt: DateTime.now(),
              ),
            );
          },
          child: Text(l10n.tr('save')),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
