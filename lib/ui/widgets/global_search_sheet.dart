import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive_layout.dart';
import '../../state/phasecue_store.dart';

/// Global offline search modal searching across exams, stages, resources, documents, and notes.
class GlobalSearchSheet extends StatefulWidget {
  const GlobalSearchSheet({
    super.key,
    required this.onOpenExam,
    this.onOpenNotes,
  });

  final void Function(String examId) onOpenExam;
  final VoidCallback? onOpenNotes;

  @override
  State<GlobalSearchSheet> createState() => _GlobalSearchSheetState();
}

class _GlobalSearchSheetState extends State<GlobalSearchSheet> {
  final _ctrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final res = store.globalSearch(_query);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollCtrl) {
        final pad = ResponsiveLayout.horizontalPadding(context);
        return Padding(
          padding: EdgeInsets.fromLTRB(
          pad,
          12,
          pad,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
          child: ResponsiveCenterBox(
            maxWidth: 820,
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.pcBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.tr('globalSearchTitle'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _ctrl,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: l10n.tr('searchExamsHint'),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _ctrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _query.trim().isEmpty
                    ? Center(
                        child: Text(
                          l10n.tr('searchExamsHint'),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      )
                    : res.isEmpty
                        ? Center(
                            child: Text(
                              l10n.tr('noMatchingExams'),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          )
                        : ListView(
                            controller: scrollCtrl,
                            children: [
                              if (res.exams.isNotEmpty) ...[
                                _Header(l10n.tr('navMyExams')),
                                ...res.exams.map((e) => ListTile(
                                      leading: Icon(
                                        Icons.school_rounded,
                                        color: context.pcPrimary,
                                      ),
                                      title: Text(e.name),
                                      subtitle: Text(
                                        '${e.organization} • ${DateFormatter.formatDate(e.examDate, l10n)}',
                                      ),
                                      onTap: () {
                                        Navigator.pop(context);
                                        widget.onOpenExam(e.id);
                                      },
                                    )),
                              ],
                              if (res.stages.isNotEmpty) ...[
                                _Header(l10n.tr('tabStages')),
                                ...res.stages.map((s) {
                                  final exam = store.findExamById(s.examId);
                                  final dateLabel = DateFormatter.formatDate(
                                    s.stageDate,
                                    l10n,
                                  );
                                  return ListTile(
                                    leading: Icon(
                                      Icons.timeline_rounded,
                                      color: context.pcGoldText,
                                    ),
                                    title: Text(s.title),
                                    subtitle: Text(
                                      exam == null
                                          ? dateLabel
                                          : '${exam.name} • $dateLabel',
                                    ),
                                    onTap: exam == null
                                        ? null
                                        : () {
                                            Navigator.pop(context);
                                            widget.onOpenExam(s.examId);
                                          },
                                  );
                                }),
                              ],
                              if (res.resources.isNotEmpty) ...[
                                _Header(l10n.tr('officialLinksResources')),
                                ...res.resources.map((r) {
                                  final exam = store.findExamById(r.examId);
                                  return ListTile(
                                    leading: Icon(
                                      Icons.link_rounded,
                                      color: context.pcInfoText,
                                    ),
                                    title: Text(r.title),
                                    subtitle: Text(
                                      r.url,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: exam == null
                                        ? null
                                        : () {
                                            Navigator.pop(context);
                                            widget.onOpenExam(r.examId);
                                          },
                                  );
                                }),
                              ],
                              if (res.documents.isNotEmpty) ...[
                                _Header(l10n.tr('navDocuments')),
                                ...res.documents.map((d) {
                                  final exam = store.findExamById(d.examId);
                                  return ListTile(
                                    leading: Icon(
                                      Icons.picture_as_pdf_rounded,
                                      color: context.pcSuccessText,
                                    ),
                                    title: Text(d.title),
                                    subtitle: Text(d.fileName),
                                    onTap: exam == null
                                        ? null
                                        : () {
                                            Navigator.pop(context);
                                            widget.onOpenExam(d.examId);
                                          },
                                  );
                                }),
                              ],
                              if (res.notes.isNotEmpty) ...[
                                _Header(l10n.tr('tabNotes')),
                                ...res.notes.map((n) {
                                  final exam = n.examId == null
                                      ? null
                                      : store.findExamById(n.examId!);
                                  return ListTile(
                                    leading: Icon(
                                      Icons.note_alt_rounded,
                                      color: context.pcAccentText,
                                    ),
                                    title: Text(n.title),
                                    subtitle: Text(
                                      n.content,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: n.examId != null
                                        ? (exam == null
                                            ? null
                                            : () {
                                                Navigator.pop(context);
                                                widget.onOpenExam(n.examId!);
                                              })
                                        : widget.onOpenNotes == null
                                            ? null
                                            : () {
                                                Navigator.pop(context);
                                                widget.onOpenNotes!();
                                              },
                                  );
                                }),
                              ],
                            ],
                          ),
              ),
            ],
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: context.pcAccentText,
          letterSpacing: 0.7,
        ),
      ),
    );
  }
}
