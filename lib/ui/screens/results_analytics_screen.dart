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
          child: TabBar(
            controller: _tabCtrl,
            isScrollable: ResponsiveLayout.isSmallPhone(context),
            tabAlignment: ResponsiveLayout.isSmallPhone(context)
                ? TabAlignment.start
                : TabAlignment.fill,
            indicatorColor: AppColors.electricViolet,
            tabs: [
              Tab(text: '${l10n.tr('resultsTab')} (${results.length})'),
              Tab(text: l10n.tr('analyticsTab')),
            ],
          ),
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
                child: const Icon(
                  Icons.bar_chart_rounded,
                  size: 46,
                  color: AppColors.lavender,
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
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.cancelled, size: 19),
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
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.electricViolet,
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
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.electricViolet,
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
            valueColor: const AlwaysStoppedAnimation<Color>(
              AppColors.electricViolet,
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
              final maxVal = r.maxScore ??
                  ((r.cutoffScore != null && r.cutoffScore! > r.totalScore)
                      ? r.cutoffScore!
                      : (r.totalScore > 0 ? r.totalScore : 100));
              final scoreRatio = (r.totalScore / maxVal).clamp(0.0, 1.0);
              final cutoffRatio = r.cutoffScore != null
                  ? (r.cutoffScore! / maxVal).clamp(0.0, 1.0)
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
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.confirmed,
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
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.gold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('${l10n.tr('cutoffScore')}: ${r.cutoffScore}'),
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

  Future<void> _openResultDialog(
    BuildContext context,
    PhaseCueStore store,
    AppLocalizations l10n,
  ) async {
    String examId = store.exams.first.id;
    final stageCtrl = TextEditingController(text: 'Preliminary / Tier I');
    final totalCtrl = TextEditingController();
    final maxCtrl = TextEditingController();
    final cutoffCtrl = TextEditingController();
    final rankCtrl = TextEditingController();
    final meritCtrl = TextEditingController();
    String qual = 'qualified';
    final sections = <SectionScore>[];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(l10n.tr('addResult')),
          content: SizedBox(
            width: ResponsiveLayout.dialogWidth(ctx, max: 480),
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
                  TextField(
                    controller: stageCtrl,
                    decoration: InputDecoration(labelText: l10n.tr('stageName')),
                  ),
                  const SizedBox(height: 10),
                  ResponsiveFieldPair(
                    breakpoint: 360,
                    spacing: 10,
                    first: TextField(
                      controller: totalCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          InputDecoration(labelText: l10n.tr('totalScore')),
                    ),
                    second: TextField(
                      controller: maxCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          InputDecoration(labelText: l10n.tr('maxScore')),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ResponsiveFieldPair(
                    breakpoint: 360,
                    spacing: 10,
                    first: TextField(
                      controller: cutoffCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          InputDecoration(labelText: l10n.tr('cutoffScore')),
                    ),
                    second: TextField(
                      controller: rankCtrl,
                      decoration:
                          InputDecoration(labelText: l10n.tr('rankLabel')),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: qual,
                    isExpanded: true,
                    decoration: InputDecoration(
                        labelText: l10n.tr('qualificationStatus')),
                    items: ['qualified', 'notQualified', 'awaited']
                        .map((q) => DropdownMenuItem(
                              value: q,
                              child: Text(l10n.tr(q)),
                            ))
                        .toList(),
                    onChanged: (v) => setDlg(() => qual = v ?? qual),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: meritCtrl,
                    decoration:
                        InputDecoration(labelText: l10n.tr('meritStatus')),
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
                          final sName = TextEditingController();
                          final sScore = TextEditingController();
                          final sMax = TextEditingController();
                          final added = await showDialog<bool>(
                            context: ctx,
                            builder: (dCtx) => AlertDialog(
                              title: Text(l10n.tr('addSection')),
                              content: SizedBox(
                                width:
                                    ResponsiveLayout.dialogWidth(dCtx, max: 380),
                                child: SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextField(
                                        controller: sName,
                                        decoration: InputDecoration(
                                            labelText: l10n.tr('sectionName')),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: sScore,
                                        keyboardType: TextInputType.number,
                                        decoration: InputDecoration(
                                            labelText: l10n.tr('sectionMarks')),
                                      ),
                                      const SizedBox(height: 8),
                                      TextField(
                                        controller: sMax,
                                        keyboardType: TextInputType.number,
                                        decoration: InputDecoration(
                                            labelText: l10n.tr('maxScore')),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dCtx, false),
                                  child: Text(l10n.tr('cancel')),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(dCtx, true),
                                  child: Text(l10n.tr('save')),
                                ),
                              ],
                            ),
                          );
                          if (added == true && sName.text.trim().isNotEmpty) {
                            setDlg(() {
                              sections.add(SectionScore(
                                name: sName.text.trim(),
                                score: double.tryParse(sScore.text.trim()) ?? 0,
                                maxScore: double.tryParse(sMax.text.trim()),
                              ));
                            });
                          }
                        },
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: Text(l10n.tr('addSection')),
                      ),
                    ],
                  ),
                  ...sections.map((s) => ListTile(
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
    if (ok == true) {
      await store.saveResult(ExamResult(
        id: _uuid.v4(),
        examId: examId,
        stageName: stageCtrl.text.trim(),
        examDate: store.findExamById(examId)?.examDate,
        sectionScores: sections,
        totalScore: double.tryParse(totalCtrl.text.trim()) ?? 0,
        maxScore: double.tryParse(maxCtrl.text.trim()),
        cutoffScore: double.tryParse(cutoffCtrl.text.trim()),
        rankText: rankCtrl.text.trim(),
        qualificationStatus: qual,
        meritStatus: meritCtrl.text.trim(),
        createdAt: DateTime.now(),
      ));
    }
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
