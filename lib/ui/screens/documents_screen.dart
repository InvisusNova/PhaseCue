import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/exam_constants.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive_layout.dart';
import '../../data/models/exam_resource.dart';
import '../../data/models/local_document.dart';
import '../../services/resource_launcher_service.dart';
import '../../state/phasecue_store.dart';
import '../widgets/resource_link_dialog.dart';
import '../widgets/status_badge.dart';
import 'pdf_viewer_screen.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _searchCtrl = TextEditingController();
  final _launcher = ResourceLauncherService();
  final _uuid = const Uuid();
  String _selectedDocCategory = '';
  String _selectedExamId = '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final query = _searchCtrl.text.trim().toLowerCase();
    final effectiveExamId =
        store.exams.any((e) => e.id == _selectedExamId) ? _selectedExamId : '';
    final effectiveDocCategory =
        ExamConstants.documentCategories.contains(_selectedDocCategory)
            ? _selectedDocCategory
            : '';

    final docs = store.documents.where((d) {
      if (effectiveExamId.isNotEmpty && d.examId != effectiveExamId) {
        return false;
      }
      if (effectiveDocCategory.isNotEmpty &&
          d.category != effectiveDocCategory) {
        return false;
      }
      if (query.isNotEmpty) {
        return d.title.toLowerCase().contains(query) ||
            d.fileName.toLowerCase().contains(query);
      }
      return true;
    }).toList();

    final resources = store.resources.where((r) {
      if (effectiveExamId.isNotEmpty && r.examId != effectiveExamId) {
        return false;
      }
      if (query.isNotEmpty) {
        return r.title.toLowerCase().contains(query) ||
            r.url.toLowerCase().contains(query);
      }
      return true;
    }).toList();

    final pad = ResponsiveLayout.horizontalPadding(context);

    Widget buildDocCard(LocalDocument d) {
      final ex = store.findExamById(d.examId);
      return Material(
        color: context.pcSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: context.pcBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => PdfViewerScreen(document: d),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      d.isPdf
                          ? Icons.picture_as_pdf_rounded
                          : Icons.insert_drive_file_rounded,
                      color: context.pcGoldText,
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            [
                              if (ex != null && ex.name.isNotEmpty) ex.name,
                              l10n.documentCategoryLabel(d.category),
                              '${(d.fileSizeBytes / 1024).toStringAsFixed(1)} ${l10n.tr('unitKb')}',
                            ].join(' • '),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    StatusBadge.availability('localFile', l10n),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: context.pcDangerText,
                        size: 19,
                      ),
                      onPressed: () => _confirmDelete(
                        context,
                        l10n,
                        () => store.deleteDocument(d),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(pad, 12, pad, 8),
          child: ResponsiveCenterBox(
            maxWidth: 1280,
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final attachBtn = FilledButton.icon(
                      onPressed: store.exams.isEmpty
                          ? null
                          : () => _attachFile(context, store, l10n),
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: Text(l10n.tr('attachLocalFile')),
                    );
                    final searchField = TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        hintText: l10n.tr('searchExamsHint'),
                      ),
                      onChanged: (_) => setState(() {}),
                    );
                    if (constraints.maxWidth < 460) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          searchField,
                          const SizedBox(height: 8),
                          attachBtn,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(child: searchField),
                        const SizedBox(width: 10),
                        attachBtn,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                ResponsiveFieldPair(
                  breakpoint: 460,
                  spacing: 10,
                  first: DropdownButtonFormField<String>(
                    key: ValueKey('docs_exam_filter_$effectiveExamId'),
                    initialValue: effectiveExamId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.tr('relatedExam'),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                    items: [
                      DropdownMenuItem(value: '', child: Text(l10n.tr('all'))),
                      ...store.exams.map((e) => DropdownMenuItem(
                            value: e.id,
                            child: Text(e.name, overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedExamId = v ?? ''),
                  ),
                  second: DropdownButtonFormField<String>(
                    key: ValueKey('docs_cat_filter_$effectiveDocCategory'),
                    initialValue: effectiveDocCategory,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.tr('category'),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                    items: [
                      DropdownMenuItem(value: '', child: Text(l10n.tr('all'))),
                      ...ExamConstants.documentCategories.map((c) =>
                          DropdownMenuItem(
                            value: c,
                            child: Text(l10n.documentCategoryLabel(c),
                                overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedDocCategory = v ?? ''),
                  ),
                ),
              ],
            ),
          ),
        ),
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
                Tab(text: '${l10n.tr('localFilesSection')} (${docs.length})'),
                Tab(
                    text:
                        '${l10n.tr('officialLinksResources')} (${resources.length})'),
              ],
            );
          }),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              docs.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(pad),
                        child: Text(
                          l10n.tr('noResourcesOrDocs'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView(
                      padding: EdgeInsets.fromLTRB(pad, 12, pad, 96),
                      children: [
                        ResponsiveCenterBox(
                          maxWidth: 1280,
                          child: AdaptiveIntrinsicGrid(
                            columnsForWidth: (w) => w >= 860 ? 2 : 1,
                            spacing: 12,
                            runSpacing: 12,
                            children: docs.map(buildDocCard).toList(),
                          ),
                        ),
                      ],
                    ),
              resources.isEmpty
                  ? Center(
                      child: Padding(
                        padding: EdgeInsets.all(pad),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.tr('noResourcesOrDocs'),
                              textAlign: TextAlign.center,
                            ),
                            if (store.exams.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: () async {
                                  final res = await showResourceLinkDialog(
                                    context,
                                    examId: store.exams.first.id,
                                  );
                                  if (res != null) await store.saveResource(res);
                                },
                                icon: const Icon(Icons.add_link_rounded),
                                label: Text(l10n.tr('addResourceLink')),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView(
                      padding: EdgeInsets.fromLTRB(pad, 12, pad, 96),
                      children: [
                        if (store.exams.isNotEmpty)
                          ResponsiveCenterBox(
                            maxWidth: 1280,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton.icon(
                                  onPressed: () async {
                                    final targetExamId = _selectedExamId.isNotEmpty &&
                                            store.findExamById(_selectedExamId) !=
                                                null
                                        ? _selectedExamId
                                        : store.exams.first.id;
                                    final res = await showResourceLinkDialog(
                                      context,
                                      examId: targetExamId,
                                    );
                                    if (res != null) {
                                      try {
                                        await store.saveResource(res);
                                      } catch (_) {
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    l10n.tr('errorGeneric'))),
                                          );
                                        }
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.add_link_rounded),
                                  label: Text(l10n.tr('addResourceLink')),
                                ),
                              ),
                            ),
                          ),
                        ResponsiveCenterBox(
                          maxWidth: 1280,
                          child: AdaptiveIntrinsicGrid(
                            columnsForWidth: (w) => w >= 860 ? 2 : 1,
                            spacing: 12,
                            runSpacing: 12,
                            children: resources.map((r) {
                              final ex = store.findExamById(r.examId);
                              return _ResourceCard(
                                res: r,
                                examName: ex?.name ?? '',
                                l10n: l10n,
                                onOpen: () async {
                                  final ok = await _launcher.openUrl(r.url);
                                  if (!ok && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              l10n.tr('openLinkFailed'))),
                                    );
                                  }
                                },
                                onCopy: () async {
                                  await _launcher.copyLink(r.url);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content:
                                              Text(l10n.tr('linkCopied'))),
                                    );
                                  }
                                },
                                onShare: () => _launcher.shareLink(
                                    title: r.title, url: r.url),
                                onDelete: () => _confirmDelete(
                                  context,
                                  l10n,
                                  () => store.deleteResource(r.id),
                                ),
                              );
                            }).toList(),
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

  Future<void> _attachFile(
    BuildContext context,
    PhaseCueStore store,
    AppLocalizations l10n,
  ) async {
    final pf = await FilePicker.pickFile();
    if (pf == null) return;
    final path = pf.path;
    if (path == null) return;

    final initialExamId = (_selectedExamId.isNotEmpty &&
            store.findExamById(_selectedExamId) != null)
        ? _selectedExamId
        : store.exams.first.id;
    final initialCategory = ExamConstants.documentCategories
            .contains(_selectedDocCategory)
        ? _selectedDocCategory
        : ExamConstants.documentCategories.first;

    if (!context.mounted) return;
    final result = await showDialog<({String title, String examId, String category})>(
      context: context,
      builder: (_) => _AttachDocDialog(
        l10n: l10n,
        exams: store.exams,
        initialTitle: pf.name,
        initialExamId: initialExamId,
        initialCategory: initialCategory,
      ),
    );
    if (result == null) return;

    try {
      final docId = _uuid.v4();
      final saved = await store.fileStorage.importLocalFile(
        sourcePath: path,
        examId: result.examId,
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
        examId: result.examId,
        title: result.title.isEmpty ? pf.name : result.title,
        category: result.category,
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
}

class _AttachDocDialog extends StatefulWidget {
  const _AttachDocDialog({
    required this.l10n,
    required this.exams,
    required this.initialTitle,
    required this.initialExamId,
    required this.initialCategory,
  });

  final AppLocalizations l10n;
  final List<dynamic> exams;
  final String initialTitle;
  final String initialExamId;
  final String initialCategory;

  @override
  State<_AttachDocDialog> createState() => _AttachDocDialogState();
}

class _AttachDocDialogState extends State<_AttachDocDialog> {
  late final TextEditingController _titleCtrl;
  late String _examId;
  late String _category;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialTitle);
    _examId = widget.initialExamId;
    _category = widget.initialCategory;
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
                key: ValueKey('attach_exam_$_examId'),
                initialValue: _examId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.tr('relatedExam')),
                items: widget.exams
                    .map((e) => DropdownMenuItem<String>(
                          value: e.id as String,
                          child: Text(e.name as String,
                              overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _examId = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                key: ValueKey('attach_cat_$_category'),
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
            examId: _examId,
            category: _category,
          )),
          child: Text(l10n.tr('save')),
        ),
      ],
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({
    required this.res,
    required this.examName,
    required this.l10n,
    required this.onOpen,
    required this.onCopy,
    required this.onShare,
    required this.onDelete,
  });

  final ExamResource res;
  final String examName;
  final AppLocalizations l10n;
  final VoidCallback onOpen;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.pcSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.pcBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  res.title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              StatusBadge.availability(res.availabilityStatus, l10n),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            examName.isEmpty
                ? l10n.resourceTypeLabel(res.resourceType)
                : '$examName • ${l10n.resourceTypeLabel(res.resourceType)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            res.url,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: context.pcAccentText),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(l10n.tr('openResource')),
              ),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  onPressed: onCopy),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.share_outlined, size: 18),
                  onPressed: onShare),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.delete_outline_rounded,
                    color: context.pcDangerText, size: 19),
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
