import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/backup_metadata.dart';
import '../../services/backup_service.dart';
import '../../services/resource_launcher_service.dart';
import '../../state/phasecue_store.dart';
import '../widgets/stat_card.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final _launcher = ResourceLauncherService();
  final _passwordCtrl = TextEditingController();
  String _format = 'json'; // json, zip, csv
  bool _encrypt = false;
  bool _exportSelectedOnly = false;
  final Set<String> _selectedExamIds = {};
  bool _busy = false;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final history = store.backupHistory;

    final pad = ResponsiveLayout.horizontalPadding(context);

    final controlCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.pcSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: AppColors.electricViolet.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.security_rounded, color: AppColors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.tr('navBackupRestore'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      l10n.tr('keepDataSafe'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(l10n.tr('backupFormat'),
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ('json', l10n.tr('formatJson')),
              ('zip', l10n.tr('formatZip')),
              ('csv', l10n.tr('formatCsv')),
            ].map((pair) {
              return ChoiceChip(
                label: Text(pair.$2),
                selected: _format == pair.$1,
                onSelected: (_) => setState(() => _format = pair.$1),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          if (store.exams.isNotEmpty) ...[
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tr('exportSelectedExams')),
                subtitle: Text(
                  _exportSelectedOnly
                      ? '${_selectedExamIds.length} / ${store.exams.length}'
                      : l10n.tr('exportAllExams'),
                ),
                value: _exportSelectedOnly,
                onChanged: (v) => setState(() => _exportSelectedOnly = v),
              ),
            ),
            if (_exportSelectedOnly)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: store.exams.map((e) {
                  final sel = _selectedExamIds.contains(e.id);
                  return FilterChip(
                    label: Text(e.name, overflow: TextOverflow.ellipsis),
                    selected: sel,
                    onSelected: (v) => setState(() {
                      if (v) {
                        _selectedExamIds.add(e.id);
                      } else {
                        _selectedExamIds.remove(e.id);
                      }
                    }),
                  );
                }).toList(),
              ),
          ],
          if (_format != 'csv') ...[
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tr('encryptBackup')),
                value: _encrypt,
                onChanged: (v) => setState(() => _encrypt = v),
              ),
            ),
            if (_encrypt)
              TextField(
                controller: _passwordCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: l10n.tr('backupPassword'),
                  hintText: l10n.tr('backupPasswordHint'),
                ),
              ),
          ],
          const SizedBox(height: 14),
          ResponsiveFieldPair(
            breakpoint: 440,
            spacing: 10,
            first: SizedBox(
              width: double.infinity,
              child: GradientActionButton(
                label: _format == 'csv'
                    ? l10n.tr('exportCsv')
                    : l10n.tr('createBackup'),
                icon: Icons.backup_rounded,
                onPressed: _busy ? null : () => _createBackup(store, l10n),
              ),
            ),
            second: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _busy ? null : () => _restoreBackup(store, l10n),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.restore_page_rounded),
                label: Text(l10n.tr('restoreBackup')),
              ),
            ),
          ),
        ],
      ),
    );

    final historySection = Container(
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
            l10n.tr('backupHistory'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          if (history.isEmpty)
            Text(l10n.tr('noBackupHistory'),
                style: Theme.of(context).textTheme.bodySmall)
          else
            ...history.map((b) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Icon(
                      b.isEncrypted
                          ? Icons.enhanced_encryption_rounded
                          : Icons.archive_outlined,
                      color: b.isEncrypted
                          ? context.pcGoldText
                          : context.pcAccentText,
                    ),
                    title: Text(
                      b.fileName,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                    subtitle: Text(
                      '${b.format.toUpperCase()} • ${b.examCount} ${l10n.tr('totalExams')} • ${DateFormatter.formatDateTime(b.createdAt, l10n)}',
                    ),
                    trailing: IconButton(
                      tooltip: l10n.tr('shareLink'),
                      icon: const Icon(Icons.share_outlined),
                      onPressed: () async {
                        final shared = await _launcher.shareLocalFile(
                          filePath: b.filePath,
                          subject: b.fileName,
                        );
                        if (!shared && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.tr('errorGeneric'))),
                          );
                        }
                      },
                    ),
                  ),
                )),
        ],
      ),
    );

    return ListView(
      padding: EdgeInsets.fromLTRB(pad, 12, pad, 96),
      children: [
        ResponsiveCenterBox(
          maxWidth: 1280,
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 900) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: controlCard),
                    const SizedBox(width: 16),
                    Expanded(flex: 5, child: historySection),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  controlCard,
                  const SizedBox(height: 16),
                  historySection,
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _createBackup(
      PhaseCueStore store, AppLocalizations l10n) async {
    if (_exportSelectedOnly && _selectedExamIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('selectAtLeastOneExam'))),
      );
      return;
    }
    if (_encrypt && _passwordCtrl.text.isEmpty && _format != 'csv') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('backupPasswordHint'))),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      final selected = _exportSelectedOnly ? _selectedExamIds : null;
      final pass = _encrypt ? _passwordCtrl.text : null;
      late BackupMetadata meta;

      if (_format == 'json') {
        meta = await store.backupService.exportJsonBackup(
          selectedExamIds: selected,
          password: pass,
        );
      } else if (_format == 'zip') {
        meta = await store.backupService.exportZipBackup(
          selectedExamIds: selected,
          password: pass,
        );
      } else {
        meta = await store.backupService.exportCsv(
          selectedExamIds: selected,
        );
      }

      await store.reloadAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.tr('backupCreated')}: ${meta.fileName}')),
      );
      await _launcher.shareLocalFile(
        filePath: meta.filePath,
        subject: meta.fileName,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreBackup(
      PhaseCueStore store, AppLocalizations l10n) async {
    setState(() => _busy = true);
    try {
      final pf = await FilePicker.pickFile();
      if (pf == null) return;
      final path = pf.path;
      if (path == null) return;

      var preview = await store.backupService.inspectBackupFile(path);

      if (preview.needsPassword && mounted) {
        final pass = await _promptPassword(l10n);
        if (pass == null) return;
        preview = await store.backupService.inspectBackupFile(
          path,
          password: pass,
        );
      }

      if (!preview.isValid || preview.bundle == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(preview.wrongPassword
                  ? l10n.tr('invalidPasswordOrFile')
                  : (preview.errorMessage ?? l10n.tr('invalidPasswordOrFile'))),
            ),
          );
        }
        return;
      }

      if (!mounted) return;
      await _showImportPreviewDialog(context, store, preview, l10n);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr('errorGeneric'))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _promptPassword(AppLocalizations l10n) {
    return showDialog<String>(
      context: context,
      builder: (_) => _BackupPasswordDialog(l10n: l10n),
    );
  }

  Future<void> _showImportPreviewDialog(
    BuildContext context,
    PhaseCueStore store,
    BackupPreviewResult preview,
    AppLocalizations l10n,
  ) async {
    final bundle = preview.bundle!;
    bool replaceExisting = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(l10n.tr('importPreview')),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${l10n.tr('totalExams')}: ${bundle.exams.length}'),
                  Text('${l10n.tr('tabStages')}: ${bundle.stages.length}'),
                  Text(
                      '${l10n.tr('officialLinksResources')}: ${bundle.resources.length}'),
                  Text('${l10n.tr('navDocuments')}: ${bundle.documents.length}'),
                  Text('${l10n.tr('navReminders')}: ${bundle.reminders.length}'),
                  Text('${l10n.tr('notesTab')}: ${bundle.notes.length}'),
                  Text('${l10n.tr('resultsTab')}: ${bundle.results.length}'),
                  if (preview.duplicateExamIds.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.gold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${l10n.tr('duplicateCheck')}: ${preview.duplicateExamIds.length} ${l10n.tr('duplicatesFound')}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: context.pcGoldText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(preview.duplicateExamNames.join(', '),
                              style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  RadioGroup<bool>(
                    groupValue: replaceExisting,
                    onChanged: (v) {
                      if (v != null) setDlg(() => replaceExisting = v);
                    },
                    child: Column(
                      children: [
                        RadioListTile<bool>(
                          value: false,
                          title: Text(l10n.tr('mergeData')),
                        ),
                        RadioListTile<bool>(
                          value: true,
                          title: Text(l10n.tr('replaceData')),
                        ),
                      ],
                    ),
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
              child: Text(l10n.tr('restoreBackup')),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      try {
        await store.applyBackupRestore(
          bundle,
          replaceExisting: replaceExisting,
          duplicateExamIds: preview.duplicateExamIds,
        );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.tr('restoreSuccess'))),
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
  }
}

class _BackupPasswordDialog extends StatefulWidget {
  const _BackupPasswordDialog({required this.l10n});

  final AppLocalizations l10n;

  @override
  State<_BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<_BackupPasswordDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.l10n.tr('backupPassword')),
      content: TextField(
        controller: _ctrl,
        obscureText: true,
        autofocus: true,
        decoration:
            InputDecoration(labelText: widget.l10n.tr('backupPasswordHint')),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.l10n.tr('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: Text(widget.l10n.tr('confirm')),
        ),
      ],
    );
  }
}
