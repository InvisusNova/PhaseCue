import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/exam_constants.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/countdown_engine.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/exam.dart';
import '../../data/models/exam_resource.dart';
import '../../data/models/exam_stage.dart';
import '../../data/models/local_document.dart';
import '../../data/models/note_item.dart';
import '../../services/resource_launcher_service.dart';
import '../../state/phasecue_store.dart';
import '../widgets/countdown_display.dart';
import '../widgets/phasecue_logo.dart';
import '../widgets/resource_link_dialog.dart';
import '../widgets/status_badge.dart';
import 'exam_form_screen.dart';
import 'pdf_viewer_screen.dart';

class ExamDetailScreen extends StatefulWidget {
  const ExamDetailScreen({
    super.key,
    required this.examId,
  });

  final String examId;

  @override
  State<ExamDetailScreen> createState() => _ExamDetailScreenState();
}

class _ExamDetailScreenState extends State<ExamDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _launcher = ResourceLauncherService();
  final _uuid = const Uuid();
  bool _savingRemoteFile = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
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
    final exam = store.findExamById(widget.examId);

    if (exam == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.tr('examDetails'))),
        body: Center(child: Text(l10n.tr('noData'))),
      );
    }

    final stages = store.stagesForExam(exam.id);
    final resources = store.resourcesForExam(exam.id);
    final docs = store.documentsForExam(exam.id);
    final notes = store.notesForExam(exam.id);
    final history = store.historyForExam(exam.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          exam.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: l10n.tr('markFavorite'),
            icon: Icon(
              exam.isFavorite
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              color: exam.isFavorite ? AppColors.gold : null,
            ),
            onPressed: () => store.toggleExamFavorite(exam),
          ),
          IconButton(
            tooltip: l10n.tr('edit'),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ExamFormScreen(
                  existingExam: exam,
                  existingStages: stages,
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (action) async {
              if (action == 'status') {
                _showStatusPicker(context, store, exam);
              } else if (action == 'duplicate') {
                await store.duplicateExam(exam);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.tr('examDuplicated'))),
                  );
                }
              } else if (action == 'archive') {
                await store.toggleExamArchived(exam);
              } else if (action == 'delete') {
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
                        style: FilledButton.styleFrom(
                            backgroundColor: AppColors.cancelled),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(l10n.tr('delete')),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await store.deleteExam(exam.id);
                  if (context.mounted) Navigator.pop(context);
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'status',
                child: Text(l10n.tr('changeStatus')),
              ),
              PopupMenuItem(
                value: 'duplicate',
                child: Text(l10n.tr('duplicate')),
              ),
              PopupMenuItem(
                value: 'archive',
                child: Text(exam.isArchived
                    ? l10n.tr('unarchive')
                    : l10n.tr('archive')),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  l10n.tr('delete'),
                  style: TextStyle(color: context.pcDangerText),
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: MediaQuery.sizeOf(context).width < 600,
          tabAlignment: MediaQuery.sizeOf(context).width < 600
              ? TabAlignment.start
              : TabAlignment.fill,
          indicatorColor: context.pcPrimary,
          tabs: [
            Tab(text: l10n.tr('tabOverview')),
            Tab(text: '${l10n.tr('tabStages')} (${stages.length})'),
            Tab(
                text:
                    '${l10n.tr('tabResourcesDocs')} (${resources.length + docs.length})'),
            Tab(text: l10n.tr('tabNotes')),
          ],
        ),
      ),
      body: ResponsiveCenterBox(
        maxWidth: 1200,
        child: TabBarView(
          controller: _tabCtrl,
          children: [
            _buildOverviewTab(context, store, exam, history, l10n),
            _buildStagesTab(context, store, exam, stages, l10n),
            _buildResourcesDocsTab(
                context, store, exam, resources, docs, l10n),
            _buildNotesTab(context, store, exam, notes, l10n),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(
    BuildContext context,
    PhaseCueStore store,
    Exam exam,
    List<dynamic> history,
    AppLocalizations l10n,
  ) {
    final heroCard = AuroraHeroBanner(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              StatusBadge.examStatus(exam.status, l10n),
              const SizedBox(width: 8),
              Flexible(
                child: StatusBadge(
                  label: exam.isOfficialDate
                      ? l10n.tr('officialDateBadge')
                      : l10n.tr('expectedDateBadge'),
                  color:
                      exam.isOfficialDate ? AppColors.confirmed : AppColors.gold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            exam.name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (exam.organization.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              exam.organization,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 16),
          LiveCountdownRing(
            targetDate: exam.examDate,
            l10n: l10n,
            subtitle: exam.examTime,
          ),
        ],
      ),
    );

    final detailsColumn = Column(
      children: [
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
              children: [
                _InfoRow(l10n.tr('organization'), exam.organization),
                _InfoRow(l10n.tr('departmentLabel'), exam.department),
                _InfoRow(l10n.tr('category'),
                    l10n.examCategoryLabel(exam.category)),
                _InfoRow(l10n.tr('examTypeLabel'),
                    l10n.examTypeLabel(exam.examType)),
                _InfoRow(l10n.tr('advtNumberLabel'), exam.advtNumber),
                _InfoRow(l10n.tr('notificationNumberLabel'),
                    exam.notificationNumber),
                if (exam.appStartDate != null || exam.appLastDate != null)
                  _InfoRow(
                    l10n.tr('applicationPeriod'),
                    '${DateFormatter.formatDate(exam.appStartDate, l10n)} — ${DateFormatter.formatDate(exam.appLastDate, l10n)}',
                  ),
                _InfoRow(
                  l10n.tr('examDate'),
                  DateFormatter.formatDate(exam.examDate, l10n),
                ),
                _InfoRow(l10n.tr('reportingTime'), exam.reportingTime),
                _InfoRow(l10n.tr('examTime'), exam.examTime),
                _InfoRow(l10n.tr('examVenue'), exam.venue),
                _InfoRow(l10n.tr('examCity'), exam.city),
                _InfoRow(l10n.tr('priority'), l10n.priorityLabel(exam.priority)),
                if (exam.officialWebsite.isNotEmpty)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.tr('officialWebsiteLabel'),
                        style: Theme.of(context).textTheme.bodySmall),
                    subtitle: Text(
                      exam.officialWebsite,
                      style: TextStyle(
                        color: context.pcPrimary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () => _launcher.openUrl(exam.officialWebsite),
                  ),
                for (final kv in exam.customFields.entries)
                  _InfoRow(kv.key, kv.value),
              ],
            ),
          ),
        ),
        if (exam.description.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.pcSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: context.pcBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.tr('descriptionLabel'),
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                Text(exam.description),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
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
                Text(l10n.tr('dateHistory'),
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                if (history.isEmpty)
                  Text(l10n.tr('noDateHistory'),
                      style: Theme.of(context).textTheme.bodySmall)
                else
                  ...history.map((h) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.history_rounded,
                            color: context.pcGoldText),
                        title: Text(
                          '${DateFormatter.formatDate(h.previousDate, l10n)} → ${DateFormatter.formatDate(h.newDate, l10n)}',
                        ),
                        subtitle: Text(
                          [
                            if (h.reason.isNotEmpty) h.reason,
                            DateFormatter.formatDate(h.changeDate, l10n),
                          ].join(' • '),
                        ),
                      )),
              ],
            ),
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final pad = ResponsiveLayout.horizontalPadding(context);
        if (constraints.maxWidth >= 820) {
          return SingleChildScrollView(
            padding: EdgeInsets.all(pad),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: heroCard),
                const SizedBox(width: 16),
                Expanded(flex: 7, child: detailsColumn),
              ],
            ),
          );
        }
        return ListView(
          padding: EdgeInsets.all(pad),
          children: [
            heroCard,
            const SizedBox(height: 16),
            detailsColumn,
          ],
        );
      },
    );
  }

  Widget _buildStagesTab(
    BuildContext context,
    PhaseCueStore store,
    Exam exam,
    List<ExamStage> stages,
    AppLocalizations l10n,
  ) {
    final completedCount = stages.where((s) => s.isCompleted).length;
    final pct = stages.isEmpty ? 0.0 : completedCount / stages.length;
    final pad = ResponsiveLayout.horizontalPadding(context);

    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 96),
      children: [
        Container(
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.tr('multiStageTimeline'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$completedCount / ${stages.length}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: context.pcAccentText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: pct,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: context.pcElevated,
                valueColor: AlwaysStoppedAnimation<Color>(
                  context.pcPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () =>
                        _openStageEditor(context, store, exam.id, stages.length),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l10n.tr('addStage')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        _addStageFromTemplates(context, store, exam.id, stages.length, l10n),
                    icon: const Icon(Icons.playlist_add_rounded, size: 18),
                    label: Text(l10n.tr('addFromTemplates')),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (stages.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.tr('noStagesYet'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          ...stages.asMap().entries.map((entry) {
            final idx = entry.key;
            final st = entry.value;
            final countdown = st.stageDate != null
                ? DateFormatter.formatCompactCountdown(
                    st.stageDate,
                    l10n,
                    format: store.settings.defaultCountdownFormat,
                  )
                : l10n.tr('dateNotSet');
            final cDays = st.stageDate != null
                ? CountdownBreakdown.compute(st.stageDate!).calendarDaysRemaining
                : null;
            final dotColor = st.isCompleted
                ? context.pcSuccessText
                : (cDays != null && cDays >= 0
                    ? context.pcPrimary
                    : AppColors.dateAwaited);

            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 40,
                    child: Column(
                      children: [
                        InkWell(
                          onTap: () => store.toggleStageCompleted(st),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: st.isCompleted
                                  ? AppColors.confirmed
                                  : dotColor.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                              border: Border.all(color: dotColor, width: 2),
                            ),
                            child: Center(
                              child: st.isCompleted
                                  ? const Icon(Icons.check_rounded,
                                      size: 18, color: AppColors.white)
                                  : Text(
                                      '${idx + 1}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: context.pcTextPrimary,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        if (idx < stages.length - 1)
                          Expanded(
                            child: Container(
                              width: 2.5,
                              color: st.isCompleted
                                  ? AppColors.confirmed.withValues(alpha: 0.5)
                                  : context.pcBorder,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.pcSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: st.isCompleted
                              ? AppColors.confirmed.withValues(alpha: 0.4)
                              : context.pcBorder,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  st.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        decoration: st.isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                ),
                              ),
                              StatusBadge(
                                label: st.isCompleted
                                    ? l10n.tr('completed')
                                    : (st.stageDate != null
                                        ? countdown
                                        : l10n.tr('pending')),
                                color: dotColor,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            [
                              DateFormatter.formatDate(st.stageDate, l10n),
                              if (st.stageTime.isNotEmpty) st.stageTime,
                              if (st.venue.isNotEmpty) st.venue,
                            ].join(' • '),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (st.notes.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(st.notes,
                                style: Theme.of(context).textTheme.bodyMedium),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: l10n.tr('markCompleted'),
                                icon: Icon(
                                  st.isCompleted
                                      ? Icons.check_box_rounded
                                      : Icons.check_box_outline_blank_rounded,
                                  size: 19,
                                  color: context.pcSuccessText,
                                ),
                                onPressed: () => store.toggleStageCompleted(st),
                              ),
                              if (idx > 0)
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: l10n.tr('moveUp'),
                                  icon: const Icon(Icons.arrow_upward_rounded,
                                      size: 18),
                                  onPressed: () => store.reorderExamStages(
                                      exam.id, idx, idx - 1),
                                ),
                              if (idx < stages.length - 1)
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: l10n.tr('moveDown'),
                                  icon: const Icon(Icons.arrow_downward_rounded,
                                      size: 18),
                                  onPressed: () => store.reorderExamStages(
                                      exam.id, idx, idx + 2),
                                ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: l10n.tr('editStage'),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                onPressed: () => _openStageEditor(
                                  context,
                                  store,
                                  exam.id,
                                  idx,
                                  existing: st,
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: l10n.tr('delete'),
                                icon: Icon(Icons.delete_outline_rounded,
                                    size: 18, color: context.pcDangerText),
                                onPressed: () => store.deleteStage(st.id),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildResourcesDocsTab(
    BuildContext context,
    PhaseCueStore store,
    Exam exam,
    List<ExamResource> resources,
    List<LocalDocument> docs,
    AppLocalizations l10n,
  ) {
    final officialLinksCard = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.pcSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: AppColors.electricViolet.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.link_rounded, color: context.pcPrimary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      l10n.tr('officialLinksResources'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: () async {
                  final res = await showResourceLinkDialog(
                    context,
                    examId: exam.id,
                  );
                  if (res != null) await store.saveResource(res);
                },
                icon: const Icon(Icons.add_link_rounded, size: 18),
                label: Text(l10n.tr('addResourceLink')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.tr('saveLocalWarning'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (_savingRemoteFile) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Flexible(child: Text(l10n.tr('savingLocally'))),
              ],
            ),
          ],
          const SizedBox(height: 12),
          if (resources.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                l10n.tr('noResourcesOrDocs'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            ...resources.map((res) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.pcCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.pcBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            res.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            res.isFavorite
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: res.isFavorite ? context.pcGoldText : null,
                            size: 20,
                          ),
                          onPressed: () => store.saveResource(
                              res.copyWith(isFavorite: !res.isFavorite)),
                        ),
                        StatusBadge.availability(
                          res.availabilityStatus,
                          l10n,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.resourceTypeLabel(res.resourceType)} • ${res.url}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (res.hasOfflineCopy)
                          FilledButton.tonalIcon(
                            onPressed: () => _openLocalCopy(
                                context,
                                store,
                                res.localDocumentId,
                                res.localFilePath!),
                            icon: const Icon(Icons.picture_as_pdf_rounded,
                                size: 16),
                            label: Text(l10n.tr('openPdfViewer')),
                          ),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final ok = await _launcher.openUrl(res.url);
                            if (!ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content:
                                        Text(l10n.tr('internetRequiredNotice'))),
                              );
                            }
                          },
                          icon: const Icon(Icons.open_in_browser_rounded,
                              size: 16),
                          label: Text(l10n.tr('openResource')),
                        ),
                        OutlinedButton.icon(
                          onPressed: () =>
                              _saveResourceLocally(context, store, res, l10n),
                          icon: const Icon(Icons.download_for_offline_outlined,
                              size: 16),
                          label: Text(l10n.tr('saveFileLocally')),
                        ),
                        IconButton(
                          tooltip: l10n.tr('copyLink'),
                          icon: const Icon(Icons.copy_rounded, size: 18),
                          onPressed: () async {
                            await _launcher.copyLink(res.url);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.tr('linkCopied'))),
                              );
                            }
                          },
                        ),
                        IconButton(
                          tooltip: l10n.tr('shareLink'),
                          icon: const Icon(Icons.share_outlined, size: 18),
                          onPressed: () => _launcher.shareLink(
                              title: res.title, url: res.url),
                        ),
                        IconButton(
                          tooltip: l10n.tr('edit'),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () async {
                            final updated = await showResourceLinkDialog(
                              context,
                              examId: exam.id,
                              existing: res,
                            );
                            if (updated != null) {
                              await store.saveResource(updated);
                            }
                          },
                        ),
                        IconButton(
                          tooltip: l10n.tr('delete'),
                          icon: Icon(Icons.delete_outline_rounded,
                              size: 18, color: context.pcDangerText),
                          onPressed: () => store.deleteResource(res.id),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );

    final localFilesCard = Material(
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
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.folder_zip_rounded,
                        color: context.pcGoldText),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.tr('localFilesSection'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                FilledButton.icon(
                  onPressed: () =>
                      _attachLocalDocument(context, store, exam.id, l10n),
                  icon: const Icon(Icons.attach_file_rounded, size: 18),
                  label: Text(l10n.tr('attachLocalFile')),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (docs.isEmpty)
              Text(
                l10n.tr('noResourcesOrDocs'),
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              ...docs.map((doc) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: context.pcCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.pcBorder),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => PdfViewerScreen(document: doc),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  doc.isPdf
                                      ? Icons.picture_as_pdf_rounded
                                      : Icons.insert_drive_file_rounded,
                                  color: context.pcSuccessText,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        doc.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                                fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${l10n.documentCategoryLabel(doc.category)} • ${(doc.fileSizeBytes / 1024).toStringAsFixed(1)} ${l10n.tr('unitKb')}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                StatusBadge.availability('localFile', l10n),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: const Icon(Icons.share_outlined,
                                      size: 18),
                                  onPressed: () => _launcher.shareLocalFile(
                                      filePath: doc.filePath,
                                      subject: doc.title),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(Icons.delete_outline_rounded,
                                      size: 18, color: context.pcDangerText),
                                  onPressed: () => store.deleteDocument(doc),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )),
          ],
        ),
      ),
    );

    final pad = ResponsiveLayout.horizontalPadding(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(pad, 16, pad, 96),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: officialLinksCard),
                const SizedBox(width: 16),
                Expanded(child: localFilesCard),
              ],
            ),
          );
        }
        return ListView(
          padding: EdgeInsets.fromLTRB(pad, 16, pad, 96),
          children: [
            officialLinksCard,
            const SizedBox(height: 16),
            localFilesCard,
          ],
        );
      },
    );
  }

  Widget _buildNotesTab(
    BuildContext context,
    PhaseCueStore store,
    Exam exam,
    List<NoteItem> notes,
    AppLocalizations l10n,
  ) {
    final pad = ResponsiveLayout.horizontalPadding(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 96),
      children: [
        if (exam.personalNotes.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: context.pcSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.pcBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.tr('personalNotes'),
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                Text(exam.personalNotes),
              ],
            ),
          ),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(l10n.tr('notesTab'),
                style: Theme.of(context).textTheme.titleMedium),
            FilledButton.icon(
              onPressed: () => _addExamNote(context, store, exam.id, l10n),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.tr('addNote')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (notes.isEmpty)
          Text(l10n.tr('noNotesYet'),
              style: Theme.of(context).textTheme.bodySmall)
        else
          AdaptiveIntrinsicGrid(
            columnsForWidth: (w) => w >= 720 ? 2 : 1,
            spacing: 12,
            runSpacing: 12,
            children: notes
                .map((n) => Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        title: Text(n.title),
                        subtitle: Text(n.content),
                        trailing: IconButton(
                          icon: Icon(Icons.delete_outline_rounded,
                              color: context.pcDangerText),
                          onPressed: () => store.deleteNote(n.id),
                        ),
                      ),
                    ))
                .toList(),
          ),
      ],
    );
  }

  Future<void> _saveResourceLocally(
    BuildContext context,
    PhaseCueStore store,
    ExamResource res,
    AppLocalizations l10n,
  ) async {
    setState(() => _savingRemoteFile = true);
    try {
      final docId = _uuid.v4();
      final result = await store.fileStorage.downloadUrlLocally(
        url: res.url,
        title: res.title,
        examId: res.examId,
        documentId: docId,
      );
      if (!context.mounted) return;
      if (result.requiresAuthOrWebpage) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(l10n.tr('saveFileLocally')),
            content: Text(l10n.tr('savedLocallyAuthRequired')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.tr('close')),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _launcher.openUrl(res.url);
                },
                child: Text(l10n.tr('openResource')),
              ),
            ],
          ),
        );
        return;
      }
      if (!result.success || result.localPath == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.errorMessage ?? l10n.tr('errorGeneric'))),
        );
        return;
      }

      final previousDoc = res.localDocumentId != null
          ? store.documents
              .where((d) => d.id == res.localDocumentId)
              .firstOrNull
          : null;
      final doc = LocalDocument(
        id: docId,
        examId: res.examId,
        stageId: res.stageId,
        title: res.title,
        category: 'officialNotification',
        filePath: result.localPath!,
        fileName: result.fileName ?? '${res.title}.pdf',
        mimeType: result.mimeType ?? 'application/pdf',
        fileSizeBytes: result.sizeBytes,
        createdAt: DateTime.now(),
      );
      await store.saveDocument(doc);
      await store.saveResource(res.copyWith(
        availabilityStatus: 'savedOffline',
        localFilePath: result.localPath,
        localDocumentId: doc.id,
      ));
      if (previousDoc != null && previousDoc.id != doc.id) {
        await store.deleteDocument(previousDoc);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('savedLocallySuccess'))),
        );
      }
    } finally {
      if (mounted) setState(() => _savingRemoteFile = false);
    }
  }

  void _openLocalCopy(
    BuildContext context,
    PhaseCueStore store,
    String? docId,
    String path,
  ) {
    final doc = store.documents.where((d) => d.id == docId).firstOrNull ??
        LocalDocument(
          id: docId ?? _uuid.v4(),
          examId: widget.examId,
          title: store.l10n.tr('defaultDocumentTitle'),
          category: 'otherDocuments',
          filePath: path,
          fileName: path.split(RegExp(r'[/\\]')).last,
          createdAt: DateTime.now(),
        );
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => PdfViewerScreen(document: doc)),
    );
  }

  Future<void> _attachLocalDocument(
    BuildContext context,
    PhaseCueStore store,
    String examId,
    AppLocalizations l10n,
  ) async {
    final pf = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'txt', 'doc', 'docx'],
    );
    if (pf == null) return;
    final srcPath = pf.path;
    if (srcPath == null) return;

    if (!context.mounted) return;
    final dialogRes = await showDialog<({String title, String category})>(
      context: context,
      builder: (_) => _ExamAttachDocDialog(
        l10n: l10n,
        initialTitle: pf.name,
        initialCategory: ExamConstants.documentCategories.first,
      ),
    );
    if (dialogRes == null) return;

    try {
      final docId = _uuid.v4();
      final saved = await store.fileStorage.importLocalFile(
        sourcePath: srcPath,
        examId: examId,
        documentId: docId,
      );
      if (!saved.success || saved.localPath == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.tr('fileImportFailed'))),
          );
        }
        return;
      }

      await store.saveDocument(LocalDocument(
        id: docId,
        examId: examId,
        title: dialogRes.title.isEmpty ? pf.name : dialogRes.title,
        category: dialogRes.category,
        filePath: saved.localPath!,
        fileName: saved.fileName ?? pf.name,
        mimeType: saved.mimeType ?? 'application/pdf',
        fileSizeBytes: saved.sizeBytes,
        createdAt: DateTime.now(),
      ));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('fileImportFailed'))),
        );
      }
    }
  }

  Future<void> _openStageEditor(
    BuildContext context,
    PhaseCueStore store,
    String examId,
    int order, {
    ExamStage? existing,
  }) async {
    final l10n = store.l10n;
    final edited = await showDialog<ExamStage>(
      context: context,
      builder: (_) => _StageEditorDialog(
        l10n: l10n,
        uuid: _uuid,
        examId: examId,
        order: order,
        existing: existing,
      ),
    );
    if (edited == null) return;
    try {
      await store.saveStage(edited);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    }
  }

  Future<void> _addStageFromTemplates(
    BuildContext context,
    PhaseCueStore store,
    String examId,
    int currentCount,
    AppLocalizations l10n,
  ) async {
    final selected = <String>{};
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(l10n.tr('addFromTemplates')),
          content: SizedBox(
            width: ResponsiveLayout.dialogWidth(ctx, max: 380),
            height: (MediaQuery.sizeOf(ctx).height * 0.55).clamp(160.0, 380.0),
            child: ListView(
              children: ExamConstants.defaultStageTemplates.map((k) {
                return CheckboxListTile(
                  value: selected.contains(k),
                  title: Text(l10n.stageTemplateLabel(k)),
                  onChanged: (v) => setDlg(() {
                    if (v == true) {
                      selected.add(k);
                    } else {
                      selected.remove(k);
                    }
                  }),
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.tr('cancel')),
            ),
            FilledButton(
              onPressed: () async {
                int idx = currentCount;
                for (final k in selected) {
                  await store.saveStage(ExamStage(
                    id: _uuid.v4(),
                    examId: examId,
                    title: l10n.stageTemplateLabel(k),
                    stageOrder: idx++,
                    createdAt: DateTime.now(),
                  ));
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(l10n.tr('addStage')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addExamNote(
    BuildContext context,
    PhaseCueStore store,
    String examId,
    AppLocalizations l10n,
  ) async {
    final result = await showDialog<({String title, String content})>(
      context: context,
      builder: (_) => _ExamNoteDialog(l10n: l10n),
    );
    if (result == null) return;
    try {
      final now = DateTime.now();
      await store.saveNote(NoteItem(
        id: _uuid.v4(),
        examId: examId,
        title: result.title,
        content: result.content,
        createdAt: now,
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

  Future<void> _showStatusPicker(
    BuildContext context,
    PhaseCueStore store,
    Exam exam,
  ) async {
    final l10n = store.l10n;
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.tr('changeStatus')),
        children: ExamConstants.examStatuses
            .map((s) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, s),
                  child: Row(
                    children: [
                      StatusBadge.examStatus(s, l10n),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
    if (picked != null) {
      await store.updateExamStatus(exam, picked);
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExamAttachDocDialog extends StatefulWidget {
  const _ExamAttachDocDialog({
    required this.l10n,
    required this.initialTitle,
    required this.initialCategory,
  });

  final AppLocalizations l10n;
  final String initialTitle;
  final String initialCategory;

  @override
  State<_ExamAttachDocDialog> createState() => _ExamAttachDocDialogState();
}

class _ExamAttachDocDialogState extends State<_ExamAttachDocDialog> {
  late final TextEditingController _titleCtrl;
  late String _category;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialTitle);
    _category = ExamConstants.documentCategories.contains(widget.initialCategory)
        ? widget.initialCategory
        : ExamConstants.documentCategories.first;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(l10n.tr('attachLocalFile')),
      content: SizedBox(
        width: ResponsiveLayout.dialogWidth(context, max: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(labelText: l10n.tr('resourceTitle')),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                key: ValueKey('exam_attach_cat_$_category'),
                initialValue: _category,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.tr('category')),
                items: ExamConstants.documentCategories
                    .map((c) => DropdownMenuItem(
                          value: c,
                          child: Text(l10n.documentCategoryLabel(c)),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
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
          onPressed: () => Navigator.pop(context, (
            title: _titleCtrl.text.trim(),
            category: _category,
          )),
          child: Text(l10n.tr('save')),
        ),
      ],
    );
  }
}

class _StageEditorDialog extends StatefulWidget {
  const _StageEditorDialog({
    required this.l10n,
    required this.uuid,
    required this.examId,
    required this.order,
    this.existing,
  });

  final AppLocalizations l10n;
  final Uuid uuid;
  final String examId;
  final int order;
  final ExamStage? existing;

  @override
  State<_StageEditorDialog> createState() => _StageEditorDialogState();
}

class _StageEditorDialogState extends State<_StageEditorDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _timeCtrl;
  late final TextEditingController _venueCtrl;
  late final TextEditingController _notesCtrl;
  DateTime? _date;
  String? _titleError;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _timeCtrl = TextEditingController(text: widget.existing?.stageTime ?? '');
    _venueCtrl = TextEditingController(text: widget.existing?.venue ?? '');
    _notesCtrl = TextEditingController(text: widget.existing?.notes ?? '');
    _date = widget.existing?.stageDate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _timeCtrl.dispose();
    _venueCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return AlertDialog(
      title: Text(
          widget.existing == null ? l10n.tr('addStage') : l10n.tr('editStage')),
      content: SizedBox(
        width: ResponsiveLayout.dialogWidth(context, max: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: l10n.tr('stageTitle'),
                  errorText: _titleError,
                ),
                onChanged: (_) {
                  if (_titleError != null) setState(() => _titleError = null);
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tr('stageDate')),
                subtitle: Text(DateFormatter.formatDate(_date, l10n)),
                trailing: const Icon(Icons.calendar_month_rounded),
                onTap: () async {
                  final p = await showDatePicker(
                    context: context,
                    initialDate: _date ?? DateTime.now(),
                    firstDate: DateTime(2015),
                    lastDate: DateTime(2040),
                  );
                  if (p != null && mounted) setState(() => _date = p);
                },
              ),
              TextField(
                controller: _timeCtrl,
                decoration: InputDecoration(labelText: l10n.tr('stageTime')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _venueCtrl,
                decoration: InputDecoration(labelText: l10n.tr('stageVenue')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.tr('stageNotes')),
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
              ExamStage(
                id: widget.existing?.id ?? widget.uuid.v4(),
                examId: widget.examId,
                title: title,
                stageOrder: widget.existing?.stageOrder ?? widget.order,
                stageDate: _date,
                stageTime: _timeCtrl.text.trim(),
                venue: _venueCtrl.text.trim(),
                notes: _notesCtrl.text.trim(),
                isCompleted: widget.existing?.isCompleted ?? false,
                completedAt: widget.existing?.completedAt,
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

class _ExamNoteDialog extends StatefulWidget {
  const _ExamNoteDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_ExamNoteDialog> createState() => _ExamNoteDialogState();
}

class _ExamNoteDialogState extends State<_ExamNoteDialog> {
  final _titleCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  String? _titleError;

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
      title: Text(l10n.tr('addNote')),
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
              const SizedBox(height: 8),
              TextField(
                controller: _contentCtrl,
                maxLines: 4,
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
            ));
          },
          child: Text(l10n.tr('save')),
        ),
      ],
    );
  }
}
