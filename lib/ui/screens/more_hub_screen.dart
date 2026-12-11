import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive_layout.dart';
import '../../state/phasecue_store.dart';
import 'dashboard_screen.dart';

class MoreHubScreen extends StatelessWidget {
  const MoreHubScreen({
    super.key,
    required this.onNavigate,
  });

  final void Function(AppSection section) onNavigate;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;

    final items = [
      (
        AppSection.reminders,
        Icons.notifications_active_outlined,
        l10n.tr('navReminders'),
        AppColors.gold,
      ),
      (
        AppSection.documents,
        Icons.folder_copy_outlined,
        l10n.tr('navDocuments'),
        AppColors.ongoing,
      ),
      (
        AppSection.notesPlanner,
        Icons.edit_note_rounded,
        l10n.tr('navNotesPlanner'),
        AppColors.lavender,
      ),
      (
        AppSection.resultsAnalytics,
        Icons.analytics_outlined,
        l10n.tr('navResultsAnalytics'),
        AppColors.confirmed,
      ),
      (
        AppSection.widgets,
        Icons.widgets_outlined,
        l10n.tr('navWidgets'),
        AppColors.electricViolet,
      ),
      (
        AppSection.backupRestore,
        Icons.backup_outlined,
        l10n.tr('navBackupRestore'),
        AppColors.postponed,
      ),
      (
        AppSection.settings,
        Icons.settings_outlined,
        l10n.tr('navSettings'),
        AppColors.mutedGrey,
      ),
    ];

    return ResponsiveCenterBox(
      maxWidth: 1080,
      child: SingleChildScrollView(
        padding: ResponsiveLayout.pagePadding(context),
        child: AdaptiveIntrinsicGrid(
          columnsForWidth: (w) =>
              w >= 840 ? 4 : (w >= 540 ? 3 : (w >= 260 ? 2 : 1)),
          spacing: 12,
          runSpacing: 12,
          children: items.map((item) {
            final (section, icon, title, color) = item;
            final fgColor = context.isDark
                ? color
                : Color.lerp(
                    color,
                    AppColors.lightTextPrimary,
                    color.computeLuminance() > 0.35 ? 0.56 : 0.40,
                  )!;
            return Material(
              color: context.pcSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: context.pcBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onNavigate(section),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: color.withValues(
                              alpha: context.isDark ? 0.16 : 0.13),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, color: fgColor, size: 22),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right_rounded, size: 18),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
