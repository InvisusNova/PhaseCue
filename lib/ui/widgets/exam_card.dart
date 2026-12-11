import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/exam.dart';
import 'status_badge.dart';

class ExamCard extends StatelessWidget {
  const ExamCard({
    super.key,
    required this.exam,
    required this.l10n,
    required this.stageCount,
    required this.completedStageCount,
    required this.onTap,
    required this.onToggleFavorite,
    this.onEdit,
    this.onDuplicate,
    this.onArchive,
    this.onDelete,
    this.countdownFormat = 'days',
  });

  final Exam exam;
  final AppLocalizations l10n;
  final int stageCount;
  final int completedStageCount;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onEdit;
  final VoidCallback? onDuplicate;
  final VoidCallback? onArchive;
  final VoidCallback? onDelete;
  final String countdownFormat;

  @override
  Widget build(BuildContext context) {
    final statusColor = StatusStyle.colorForStatus(exam.status);
    final countdown = DateFormatter.formatCompactCountdown(
      exam.examDate,
      l10n,
      format: countdownFormat,
    );

    return Material(
      color: context.pcSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.pcBorder),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(18),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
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
                                    exam.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    [
                                      if (exam.organization.isNotEmpty)
                                        exam.organization,
                                      l10n.examCategoryLabel(exam.category),
                                      if (exam.advtNumber.isNotEmpty)
                                        exam.advtNumber,
                                    ].join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: l10n.tr('markFavorite'),
                              onPressed: onToggleFavorite,
                              icon: Icon(
                                exam.isFavorite
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                color: exam.isFavorite
                                    ? context.pcGoldText
                                    : context.pcTextSecondary,
                              ),
                            ),
                            if (onEdit != null ||
                                onDuplicate != null ||
                                onArchive != null ||
                                onDelete != null)
                              PopupMenuButton<String>(
                                padding: EdgeInsets.zero,
                                iconSize: 20,
                                onSelected: (v) {
                                  if (v == 'edit') onEdit?.call();
                                  if (v == 'dup') onDuplicate?.call();
                                  if (v == 'arch') onArchive?.call();
                                  if (v == 'del') onDelete?.call();
                                },
                                itemBuilder: (_) => [
                                  if (onEdit != null)
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text(l10n.tr('edit')),
                                    ),
                                  if (onDuplicate != null)
                                    PopupMenuItem(
                                      value: 'dup',
                                      child: Text(l10n.tr('duplicate')),
                                    ),
                                  if (onArchive != null)
                                    PopupMenuItem(
                                      value: 'arch',
                                      child: Text(exam.isArchived
                                          ? l10n.tr('unarchive')
                                          : l10n.tr('archive')),
                                    ),
                                  if (onDelete != null)
                                    PopupMenuItem(
                                      value: 'del',
                                      child: Text(
                                        l10n.tr('delete'),
                                        style: TextStyle(
                                            color: context.pcDangerText),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            StatusBadge.examStatus(exam.status, l10n),
                            StatusBadge(
                              label: DateFormatter.formatDate(
                                  exam.examDate, l10n),
                              color: AppColors.lavender,
                              icon: Icons.calendar_today_rounded,
                            ),
                            if (exam.examDate != null)
                              StatusBadge(
                                label: countdown,
                                color: AppColors.gold,
                                icon: Icons.timer_outlined,
                              ),
                            if (stageCount > 0)
                              StatusBadge(
                                label:
                                    '$completedStageCount/$stageCount ${l10n.tr('tabStages')}',
                                color: AppColors.ongoing,
                                icon: Icons.linear_scale_rounded,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
