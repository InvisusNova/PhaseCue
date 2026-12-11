import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive_layout.dart';
import 'stat_card.dart';

/// First-launch empty state shown whenever the user's real database has 0 exams.
class EmptyExamsStateCard extends StatelessWidget {
  const EmptyExamsStateCard({
    super.key,
    required this.l10n,
    required this.onAddFirstExam,
    required this.onImportBackup,
    required this.onHowItWorks,
    required this.onTryDemoMode,
    required this.onOpenSettings,
  });

  final AppLocalizations l10n;
  final VoidCallback onAddFirstExam;
  final VoidCallback onImportBackup;
  final VoidCallback onHowItWorks;
  final VoidCallback onTryDemoMode;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final small = ResponsiveLayout.isSmallPhone(context);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(small ? 16 : 22),
      decoration: BoxDecoration(
        color: context.pcSurface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.electricViolet.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: small ? 58 : 72,
            height: small ? 58 : 72,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.royalPurple.withValues(alpha: 0.25),
                  AppColors.electricViolet.withValues(alpha: 0.14),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.electricViolet.withValues(alpha: 0.45),
              ),
            ),
            child: Icon(
              Icons.event_available_rounded,
              size: small ? 30 : 36,
              color: context.pcAccentText,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.tr('noExamsYet'),
            textAlign: TextAlign.center,
            style: small
                ? Theme.of(context).textTheme.titleLarge
                : Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Text(
              l10n.tr('noExamsYetSub'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: SizedBox(
              width: double.infinity,
              child: GradientActionButton(
                label: '+ ${l10n.tr('addFirstExam')}',
                onPressed: onAddFirstExam,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _MiniEmptyAction(
                icon: Icons.upload_file_rounded,
                label: l10n.tr('importBackup'),
                onTap: onImportBackup,
              ),
              _MiniEmptyAction(
                icon: Icons.help_outline_rounded,
                label: l10n.tr('howItWorks'),
                onTap: onHowItWorks,
              ),
              _MiniEmptyAction(
                icon: Icons.play_circle_outline_rounded,
                label: l10n.tr('tryDemoMode'),
                onTap: onTryDemoMode,
              ),
              _MiniEmptyAction(
                icon: Icons.settings_outlined,
                label: l10n.tr('navSettings'),
                onTap: onOpenSettings,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniEmptyAction extends StatelessWidget {
  const _MiniEmptyAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: context.pcTextPrimary,
        side: BorderSide(color: context.pcBorder),
        backgroundColor: context.pcCard,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon, size: 16, color: context.pcAccentText),
      label: Text(label, style: const TextStyle(fontSize: 12.5)),
    );
  }
}
