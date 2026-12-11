import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/exam_result.dart';
import '../../state/phasecue_store.dart';
import '../widgets/stat_card.dart';
import '../widgets/status_badge.dart';

class ResultsAnalyticsScreen extends StatefulWidget {
  const ResultsAnalyticsScreen({super.key});

  @override
  State<ResultsAnalyticsScreen> createState() => _ResultsAnalyticsScreenState();
}

class _ResultsAnalyticsScreenState extends State<ResultsAnalyticsScreen>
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
    final results = store.results;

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
                Tab(text: '${l10n.tr('resultsTab')} (${results.length})'),
                Tab(text: l10n.tr('analyticsTab')),
              ],
            );
          }),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildResultsTab(context, store, results, l10n),
              _buildAnalyticsTab(context, store, results, l10n),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultsTab(
    BuildContext context,
    PhaseCueStore store,
    List<ExamResult> results,
    AppLocalizations l10n,
  ) {
    if (results.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.royalPurple.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.bar_chart_rounded,
                  size: 46,
                  color: context.pcAccentText,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.tr('noResultsYet'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Text(
                  l10n.tr('noResultsYetSub'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 18),
              GradientActionButton(
                label: '+ ${l10n.tr('addResult')}',
                onPressed: store.exams.isEmpty
                    ? null
                    : () => _openResultDialog(context, store, l10n),
              ),
            ],
          ),
        ),
      );
    }

    final pad = ResponsiveLayout.horizontalPadding(context);

    Widget buildResultCard(ExamResult r) {
      final exam = store.findExamById(r.examId);
      final statusColor = r.qualificationStatus == 'qualified'
          ? AppColors.confirmed
          : (r.qualificationStatus == 'notQualified'
              ? AppColors.cancelled
              : AppColors.gold);

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.pcSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.pcBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exam?.name ?? r.stageName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${r.stageName}${r.examDate != null ? " • ${DateFormatter.formatDate(r.examDate, l10n)}" : ""}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatusBadge(
                          label: l10n.tr(r.qualificationStatus),
                          color: statusColor,
                          compact: true,
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.delete_outline_rounded,
                              color: context.pcDangerText, size: 19),
                          onPressed: () => store.deleteResult(r.id),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _MetricChip(
                  l10n.tr('totalScore'),
                  r.maxScore != null
                      ? '${r.totalScore} / ${r.maxScore}'
                      : '${r.totalScore}',
                ),
                if (r.cutoffScore != null)
                  _MetricChip(l10n.tr('cutoffScore'), '${r.cutoffScore}'),
                if (r.rankText.isNotEmpty)
                  _MetricChip(l10n.tr('rankLabel'), r.rankText),
                if (r.meritStatus.isNotEmpty)
                  _MetricChip(l10n.tr('meritStatus'), r.meritStatus),
              ],
            ),
            if (r.sectionScores.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 6),
              ...r.sectionScores.map((s) {
                final ratio = (s.maxScore != null && s.maxScore! > 0)
                    ? (s.score / s.maxScore!).clamp(0.0, 1.0)
                    : 0.7;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(s.name,
                                style: const TextStyle(fontSize: 12.5)),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            s.maxScore != null
                                ? '${s.score} / ${s.maxScore}'
                                : '${s.score}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: ratio,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(6),
                        backgroundColor: context.pcElevated,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          context.pcPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      );
    }

    return ListView(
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
                    onPressed: store.exams.isEmpty
                        ? null
                        : () => _openResultDialog(context, store, l10n),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.tr('addResult')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AdaptiveIntrinsicGrid(
                columnsForWidth: (w) => w >= 860 ? 2 : 1,
                spacing: 14,
                runSpacing: 14,
                children: results.map(buildResultCard).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAnalyticsTab(
    BuildContext context,
    PhaseCueStore store,
    List<ExamResult> results,
    AppLocalizations l10n,
  ) {
    final statusData = [
      (l10n.tr('upcomingExams'), store.upcomingCount, AppColors.upcoming),
      (l10n.tr('ongoingExams'), store.ongoingCount, AppColors.ongoing),
      (l10n.tr('completedExams'), store.completedCount, AppColors.completed),
      (l10n.tr('postponedExams'), store.postponedCount, AppColors.postponed),
      (l10n.tr('cancelledExams'), store.cancelledCount, AppColors.cancelled),
    ];
    final total = store.totalExamsCount;
    final progressPct = (store.overallPreparationProgress * 100).round();

    final pad = ResponsiveLayout.horizontalPadding(context);

    final donutChart = SizedBox(
      width: 118,
      height: 118,
      child: CustomPaint(
        painter: _DonutChartPainter(
          segments: statusData.map((s) => (s.$2.toDouble(), s.$3)).toList(),
          trackColor: context.pcElevated,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$total',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.tr('totalExams'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final legendColumn = Column(
      children: statusData.map((s) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: s.$3, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(s.$1)),
              const SizedBox(width: 8),
              Text(
                '${s.$2}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        );
      }).toList(),
    );

    final statusBreakdownCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.pcSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.pcBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.tr('examsByStatus'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 340) {
                return Column(
                  children: [
                    Center(child: donutChart),
                    const SizedBox(height: 16),
                    legendColumn,
                  ],
                );
              }
              return Row(
                children: [
                  donutChart,
                  const SizedBox(width: 20),
                  Expanded(child: legendColumn),
                ],
              );
            },
          ),
        ],
      ),
    );

    final prepProgressCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.pcSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.pcBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.tr('preparationProgress'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$progressPct%',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: context.pcPrimary,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: store.overallPreparationProgress,
            minHeight: 10,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: context.pcElevated,
            valueColor: AlwaysStoppedAnimation<Color>(
              context.pcPrimary,
            ),
          ),
        ],
      ),
    );

    final scoreComparisonCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.pcSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.pcBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.tr('scoreVsCutoff'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          if (results.isEmpty)
            Text(l10n.tr('noResultsYet'),
                style: Theme.of(context).textTheme.bodySmall)
          else
            ...results.map((r) {
              final ex = store.findExamById(r.examId);
              final fallbackMax =
                  (r.cutoffScore != null && r.cutoffScore! > r.totalScore)
                      ? r.cutoffScore!
                      : (r.totalScore > 0 ? r.totalScore : 100.0);
              final maxVal = (r.maxScore != null && r.maxScore! > 0)
                  ? r.maxScore!
                  : (fallbackMax > 0 ? fallbackMax : 100.0);
              final scoreRatio = _safeRatio(r.totalScore, maxVal);
              final cutoffRatio = r.cutoffScore != null
                  ? _safeRatio(r.cutoffScore!, maxVal)
                  : null;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${ex?.name ?? ""} — ${r.stageName}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: LinearProgressIndicator(
                            value: scoreRatio,
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(6),
                            backgroundColor: context.pcElevated,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              context.pcSuccessText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${r.totalScore}'),
                      ],
                    ),
                    if (cutoffRatio != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: LinearProgressIndicator(
                              value: cutoffRatio,
                              minHeight: 6,
                              borderRadius: BorderRadius.circular(6),
                              backgroundColor: context.pcElevated,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                context.pcGoldText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              '${l10n.tr('cutoffScore')}: ${r.cutoffScore}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 14, pad, 96),
      children: [
        ResponsiveCenterBox(
          maxWidth: 1280,
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 880) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          statusBreakdownCard,
                          const SizedBox(height: 16),
                          prepProgressCard,
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(flex: 7, child: scoreComparisonCard),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  statusBreakdownCard,
                  const SizedBox(height: 16),
                  prepProgressCard,
                  const SizedBox(height: 16),
                  scoreComparisonCard,
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  double _safeRatio(double value, double maxVal) {
    if (!value.isFinite || !maxVal.isFinite || maxVal <= 0) return 0.0;
    return (value / maxVal).clamp(0.0, 1.0);
  }

  Future<void> _openResultDialog(
    BuildContext context,
    PhaseCueStore store,
    AppLocalizations l10n,
  ) async {
    if (store.exams.isEmpty) return;
    final created = await showDialog<ExamResult>(
      context: context,
      builder: (_) => _AddResultDialog(
        store: store,
        l10n: l10n,
        id: _uuid.v4(),
      ),
    );
    if (created != null) {
      await store.saveResult(created);
    }
  }
}

class _AddResultDialog extends StatefulWidget {
  const _AddResultDialog({
    required this.store,
    required this.l10n,
    required this.id,
  });

  final PhaseCueStore store;
  final AppLocalizations l10n;
  final String id;

  @override
  State<_AddResultDialog> createState() => _AddResultDialogState();
}

class _AddResultDialogState extends State<_AddResultDialog> {
  late String _examId;
  final _stageCtrl = TextEditingController();
  final _totalCtrl = TextEditingController();
  final _maxCtrl = TextEditingController();
  final _cutoffCtrl = TextEditingController();
  final _rankCtrl = TextEditingController();
  final _meritCtrl = TextEditingController();
  String _qual = 'qualified';
  final List<SectionScore> _sections = [];

  @override
  void initState() {
    super.initState();
    _examId = widget.store.exams.first.id;
  }

  @override
  void dispose() {
    for (final c in [
      _stageCtrl,
      _totalCtrl,
      _maxCtrl,
      _cutoffCtrl,
      _rankCtrl,
      _meritCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final exams = widget.store.exams;
    final effectiveExamId = exams.any((e) => e.id == _examId)
        ? _examId
        : (exams.isNotEmpty ? exams.first.id : '');

    return AlertDialog(
      title: Text(l10n.tr('addResult')),
      content: SizedBox(
        width: ResponsiveLayout.dialogWidth(context, max: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (exams.isNotEmpty)
                DropdownButtonFormField<String>(
                  key: ValueKey('result_exam_$effectiveExamId'),
                  initialValue: effectiveExamId,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.tr('relatedExam')),
                  items: exams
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
              TextField(
                controller: _stageCtrl,
                decoration: InputDecoration(labelText: l10n.tr('stageName')),
              ),
              const SizedBox(height: 10),
              ResponsiveFieldPair(
                breakpoint: 360,
                spacing: 10,
                first: TextField(
                  controller: _totalCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.tr('totalScore')),
                ),
                second: TextField(
                  controller: _maxCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.tr('maxScore')),
                ),
              ),
              const SizedBox(height: 10),
              ResponsiveFieldPair(
                breakpoint: 360,
                spacing: 10,
                first: TextField(
                  controller: _cutoffCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.tr('cutoffScore')),
                ),
                second: TextField(
                  controller: _rankCtrl,
                  decoration: InputDecoration(labelText: l10n.tr('rankLabel')),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _qual,
                isExpanded: true,
                decoration:
                    InputDecoration(labelText: l10n.tr('qualificationStatus')),
                items: ['qualified', 'notQualified', 'awaited']
                    .map((q) => DropdownMenuItem(
                          value: q,
                          child: Text(l10n.tr(q)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _qual = v ?? _qual),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _meritCtrl,
                decoration: InputDecoration(labelText: l10n.tr('meritStatus')),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l10n.tr('sectionScores')),
                  TextButton.icon(
                    onPressed: () async {
                      final added = await showDialog<SectionScore>(
                        context: context,
                        builder: (_) => _AddSectionDialog(l10n: l10n),
                      );
                      if (added != null && mounted) {
                        setState(() => _sections.add(added));
                      }
                    },
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(l10n.tr('addSection')),
                  ),
                ],
              ),
              ..._sections.map((s) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.name),
                    trailing: Text('${s.score}/${s.maxScore ?? "-"}'),
                  )),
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
          onPressed: effectiveExamId.isEmpty
              ? null
              : () {
                  final stageText = _stageCtrl.text.trim();
                  Navigator.pop(
                    context,
                    ExamResult(
                      id: widget.id,
                      examId: effectiveExamId,
                      stageName:
                          stageText.isEmpty ? l10n.tr('stageName') : stageText,
                      examDate: widget.store.findExamById(effectiveExamId)?.examDate,
                      sectionScores: List<SectionScore>.from(_sections),
                      totalScore: double.tryParse(_totalCtrl.text.trim()) ?? 0,
                      maxScore: double.tryParse(_maxCtrl.text.trim()),
                      cutoffScore: double.tryParse(_cutoffCtrl.text.trim()),
                      rankText: _rankCtrl.text.trim(),
                      qualificationStatus: _qual,
                      meritStatus: _meritCtrl.text.trim(),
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

class _AddSectionDialog extends StatefulWidget {
  const _AddSectionDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_AddSectionDialog> createState() => _AddSectionDialogState();
}

class _AddSectionDialogState extends State<_AddSectionDialog> {
  final _nameCtrl = TextEditingController();
  final _scoreCtrl = TextEditingController();
  final _maxCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _scoreCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.tr('addSection')),
      content: SizedBox(
        width: ResponsiveLayout.dialogWidth(context, max: 380),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameCtrl,
                decoration: InputDecoration(labelText: l10n.tr('sectionName')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _scoreCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.tr('sectionMarks')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _maxCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l10n.tr('maxScore')),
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
            final name = _nameCtrl.text.trim();
            if (name.isEmpty) {
              Navigator.pop(context);
              return;
            }
            Navigator.pop(
              context,
              SectionScore(
                name: name,
                score: double.tryParse(_scoreCtrl.text.trim()) ?? 0,
                maxScore: double.tryParse(_maxCtrl.text.trim()),
              ),
            );
          },
          child: Text(l10n.tr('save')),
        ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.pcCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.pcBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  const _DonutChartPainter({
    required this.segments,
    required this.trackColor,
  });

  final List<(double value, Color color)> segments;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide / 2) - 8;
    const stroke = 13.0;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, 6.283185, false, trackPaint);

    final total = segments.fold<double>(0, (acc, s) => acc + s.$1);
    if (total <= 0) return;

    double start = -1.570796;
    for (final seg in segments) {
      if (seg.$1 <= 0) continue;
      final sweep = (seg.$1 / total) * 6.283185;
      final p = Paint()
        ..color = seg.$2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.butt
        ..strokeWidth = stroke;
      canvas.drawArc(rect, start, sweep, false, p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) => true;
}
