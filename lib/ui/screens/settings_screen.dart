import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/exam_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive_layout.dart';
import '../../state/phasecue_store.dart';
import '../widgets/phasecue_logo.dart';
import 'dashboard_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.onNavigate,
  });

  final void Function(AppSection section) onNavigate;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final settings = store.settings;

    final pad = ResponsiveLayout.horizontalPadding(context);

    final languageCard = _SectionCard(
      title: l10n.tr('languageSetting'),
      icon: Icons.translate_rounded,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 380) {
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ('en', l10n.tr('languageEnglish'), Icons.language_rounded),
                ('hi', l10n.tr('languageHindi'), Icons.g_translate_rounded),
              ].map((item) {
                return ChoiceChip(
                  avatar: Icon(item.$3, size: 16),
                  label: Text(item.$2),
                  selected: settings.localeCode == item.$1,
                  onSelected: (_) => store.setLocaleCode(item.$1),
                );
              }).toList(),
            );
          }
          return SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'en',
                label: Text(l10n.tr('languageEnglish')),
                icon: const Icon(Icons.language_rounded, size: 17),
              ),
              ButtonSegment(
                value: 'hi',
                label: Text(l10n.tr('languageHindi')),
                icon: const Icon(Icons.g_translate_rounded, size: 17),
              ),
            ],
            selected: {settings.localeCode},
            onSelectionChanged: (sel) {
              if (sel.isNotEmpty) store.setLocaleCode(sel.first);
            },
          );
        },
      ),
    );

    final appearanceCard = _SectionCard(
      title: l10n.tr('appearance'),
      icon: Icons.palette_outlined,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 380) {
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ('dark', l10n.tr('themeDark')),
                ('light', l10n.tr('themeLight')),
                ('system', l10n.tr('themeSystem')),
              ].map((item) {
                return ChoiceChip(
                  label: Text(item.$2),
                  selected: settings.themePreference == item.$1,
                  onSelected: (_) => store.setThemePreference(item.$1),
                );
              }).toList(),
            );
          }
          return SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'dark',
                label: Text(l10n.tr('themeDark')),
              ),
              ButtonSegment(
                value: 'light',
                label: Text(l10n.tr('themeLight')),
              ),
              ButtonSegment(
                value: 'system',
                label: Text(l10n.tr('themeSystem')),
              ),
            ],
            selected: {settings.themePreference},
            onSelectionChanged: (sel) {
              if (sel.isNotEmpty) store.setThemePreference(sel.first);
            },
          );
        },
      ),
    );

    final countdownCard = _SectionCard(
      title: l10n.tr('defaultCountdownFormat'),
      icon: Icons.timer_outlined,
      child: DropdownButtonFormField<String>(
        initialValue: settings.defaultCountdownFormat,
        isExpanded: true,
        items: ExamConstants.countdownFormats
            .map((f) => DropdownMenuItem(
                  value: f,
                  child: Text(l10n.countdownFormatLabel(f)),
                ))
            .toList(),
        onChanged: (v) {
          if (v != null) store.setDefaultCountdownFormat(v);
        },
      ),
    );

    final quickLinksCard = Material(
      color: context.pcSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: context.pcBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.widgets_outlined, color: context.pcPrimary),
            title: Text(l10n.tr('navWidgets')),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => onNavigate(AppSection.widgets),
          ),
          const Divider(height: 1),
          ListTile(
            leading:
                Icon(Icons.notifications_none_rounded, color: context.pcGoldText),
            title: Text(l10n.tr('navReminders')),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => onNavigate(AppSection.reminders),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.backup_outlined, color: context.pcSuccessText),
            title: Text(l10n.tr('navBackupRestore')),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => onNavigate(AppSection.backupRestore),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(
              store.isDemoMode
                  ? Icons.stop_circle_outlined
                  : Icons.play_circle_outline_rounded,
              color: context.pcAccentText,
            ),
            title: Text(store.isDemoMode
                ? l10n.tr('exitDemoMode')
                : l10n.tr('tryDemoMode')),
            onTap: () async {
              try {
                if (store.isDemoMode) {
                  await store.exitDemoMode();
                } else {
                  await store.enterDemoMode();
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.tr('errorGeneric'))),
                  );
                }
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.delete_forever_outlined,
                color: context.pcDangerText),
            title: Text(
              l10n.tr('clearAllData'),
              style: TextStyle(color: context.pcDangerText),
            ),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(l10n.tr('clearAllData')),
                  content: Text(l10n.tr('clearAllDataConfirm')),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(l10n.tr('cancel')),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.cancelled),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(l10n.tr('confirm')),
                    ),
                  ],
                ),
              );
              if (ok == true) {
                try {
                  await store.clearAllLocalData();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.tr('dataCleared'))),
                    );
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.tr('errorGeneric'))),
                    );
                  }
                }
              }
            },
          ),
        ],
      ),
    );

    final aboutCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.pcSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.pcBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhaseCueLogo(
            size: 36,
            showTagline: true,
            tagline: l10n.tr('appTagline'),
          ),
          const SizedBox(height: 10),
          Text(l10n.tr('aboutBody'),
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 6),
          Text(
            l10n.tr('offlineOwnerNote'),
            style: TextStyle(
              color: context.pcSuccessText,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 12, pad, 96),
      children: [
        ResponsiveCenterBox(
          maxWidth: 1120,
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 860) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          languageCard,
                          const SizedBox(height: 14),
                          appearanceCard,
                          const SizedBox(height: 14),
                          countdownCard,
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          quickLinksCard,
                          const SizedBox(height: 16),
                          aboutCard,
                        ],
                      ),
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  languageCard,
                  const SizedBox(height: 14),
                  appearanceCard,
                  const SizedBox(height: 14),
                  countdownCard,
                  const SizedBox(height: 14),
                  quickLinksCard,
                  const SizedBox(height: 16),
                  aboutCard,
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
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
            children: [
              Icon(icon, size: 19, color: AppColors.electricViolet),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
