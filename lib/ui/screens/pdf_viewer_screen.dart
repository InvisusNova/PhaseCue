import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../data/models/local_document.dart';
import '../../services/resource_launcher_service.dart';
import '../../state/phasecue_store.dart';

/// Integrated offline PDF and document viewer with page navigation, zoom,
/// persistent bookmarks, file info, and external application handoff.
///
/// Uses [PdfView] + [PdfController] on Windows (where [PdfViewPinch] is
/// unsupported by `pdfx`) and [PdfViewPinch] + [PdfControllerPinch] on mobile/macOS.
class PdfViewerScreen extends StatefulWidget {
  const PdfViewerScreen({
    super.key,
    required this.document,
  });

  final LocalDocument document;

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  final _launcher = ResourceLauncherService();
  PdfControllerPinch? _pinchController;
  PdfController? _simpleController;
  bool _supported = true;
  bool _fileExists = true;
  bool _loadFailed = false;
  int _currentPage = 1;
  int _totalPages = 0;
  late List<int> _bookmarks;

  bool get _useSimpleController => !kIsWeb && Platform.isWindows;
  bool get _hasActiveController =>
      _pinchController != null || _simpleController != null;

  @override
  void initState() {
    super.initState();
    _bookmarks = List<int>.from(widget.document.bookmarks);
    _initDocument();
  }

  @override
  void didUpdateWidget(covariant PdfViewerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document.id != widget.document.id ||
        oldWidget.document.filePath != widget.document.filePath) {
      _pinchController?.dispose();
      _pinchController = null;
      _simpleController?.dispose();
      _simpleController = null;
      _supported = true;
      _fileExists = true;
      _loadFailed = false;
      _currentPage = 1;
      _totalPages = 0;
      _bookmarks = List<int>.from(widget.document.bookmarks);
      _initDocument();
    }
  }

  Future<void> _initDocument() async {
    final exists = await File(widget.document.filePath).exists();
    if (!exists) {
      if (mounted) setState(() => _fileExists = false);
      return;
    }

    if (!widget.document.isPdf) return;

    final supported = await hasPdfSupport();
    if (!mounted) return;
    if (!supported) {
      setState(() => _supported = false);
      return;
    }

    if (_useSimpleController) {
      _simpleController = PdfController(
        document: PdfDocument.openFile(widget.document.filePath),
      );
    } else {
      _pinchController = PdfControllerPinch(
        document: PdfDocument.openFile(widget.document.filePath),
      );
    }
    if (mounted) setState(() {});
  }

  Future<void> _openExternally(AppLocalizations l10n) async {
    final ok = await _launcher.openLocalFileExternally(widget.document.filePath);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('openLinkFailed'))),
      );
    }
  }

  @override
  void dispose() {
    _pinchController?.dispose();
    _simpleController?.dispose();
    super.dispose();
  }

  Future<void> _toggleBookmark() async {
    final store = context.read<PhaseCueStore>();
    setState(() {
      if (_bookmarks.contains(_currentPage)) {
        _bookmarks.remove(_currentPage);
      } else {
        _bookmarks.add(_currentPage);
        _bookmarks.sort();
      }
    });
    await store.saveDocument(widget.document.copyWith(bookmarks: _bookmarks));
  }

  Future<void> _goToPage(int page) async {
    const dur = Duration(milliseconds: 220);
    const curve = Curves.easeOut;
    if (_pinchController != null) {
      await _pinchController!.animateToPage(
        pageNumber: page,
        duration: dur,
        curve: curve,
      );
    } else if (_simpleController != null) {
      await _simpleController!.animateToPage(
        page,
        duration: dur,
        curve: curve,
      );
    }
  }

  void _zoomBy(double factor) {
    final ctrl = _pinchController;
    if (ctrl == null) return;
    final next = ctrl.value.clone()..scaleByDouble(factor, factor, 1, 1);
    ctrl.goTo(destination: next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<PhaseCueStore>().l10n;
    final doc = widget.document;
    final isBookmarked = _bookmarks.contains(_currentPage);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(doc.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (_totalPages > 0)
              Text(
                '${l10n.tr('pageOf')} $_currentPage / $_totalPages',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        actions: [
          if (doc.isPdf && _supported && _fileExists) ...[
            IconButton(
              tooltip: isBookmarked
                  ? l10n.tr('removeBookmark')
                  : l10n.tr('addBookmark'),
              icon: Icon(
                isBookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: isBookmarked ? context.pcGoldText : null,
              ),
              onPressed: _toggleBookmark,
            ),
            IconButton(
              tooltip: l10n.tr('bookmarks'),
              icon: const Icon(Icons.bookmarks_outlined),
              onPressed: () => _showBookmarksSheet(l10n),
            ),
          ],
          IconButton(
            tooltip: l10n.tr('fileInfo'),
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => _showFileInfo(l10n),
          ),
          IconButton(
            tooltip: l10n.tr('openExternalApp'),
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () => _openExternally(l10n),
          ),
        ],
      ),
      body: !_fileExists
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.tr('avail_unavailable'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            )
          : doc.isImage
              ? InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 6,
                  child: Center(
                    child: Image.file(
                      File(doc.filePath),
                      errorBuilder: (_, _, _) => Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.broken_image_outlined,
                                size: 48, color: context.pcDangerText),
                            const SizedBox(height: 10),
                            Text(
                              l10n.tr('openLinkFailed'),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: () => _openExternally(l10n),
                              icon: const Icon(Icons.open_in_new_rounded),
                              label: Text(l10n.tr('openExternalApp')),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
              : (!doc.isPdf || !_supported || !_hasActiveController || _loadFailed)
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _loadFailed
                                  ? Icons.error_outline_rounded
                                  : Icons.picture_as_pdf_rounded,
                              size: 56,
                              color: _loadFailed
                                  ? context.pcDangerText
                                  : context.pcAccentText,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _loadFailed
                                  ? l10n.tr('openLinkFailed')
                                  : doc.fileName,
                              style: Theme.of(context).textTheme.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () => _openExternally(l10n),
                              icon: const Icon(Icons.open_in_new_rounded),
                              label: Text(l10n.tr('openExternalApp')),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Stack(
                      children: [
                        if (_simpleController != null)
                          PdfView(
                            controller: _simpleController!,
                            scrollDirection: Axis.vertical,
                            backgroundDecoration: BoxDecoration(
                              color: context.pcScaffold,
                            ),
                            onDocumentLoaded: (pdfDoc) {
                              if (mounted) {
                                setState(() => _totalPages = pdfDoc.pagesCount);
                              }
                            },
                            onDocumentError: (_) {
                              if (mounted) {
                                setState(() => _loadFailed = true);
                              }
                            },
                            onPageChanged: (page) {
                              if (mounted) setState(() => _currentPage = page);
                            },
                          )
                        else
                          PdfViewPinch(
                            controller: _pinchController!,
                            backgroundDecoration: BoxDecoration(
                              color: context.pcScaffold,
                            ),
                            onDocumentLoaded: (pdfDoc) {
                              if (mounted) {
                                setState(() => _totalPages = pdfDoc.pagesCount);
                              }
                            },
                            onDocumentError: (_) {
                              if (mounted) {
                                setState(() => _loadFailed = true);
                              }
                            },
                            onPageChanged: (page) {
                              if (mounted) setState(() => _currentPage = page);
                            },
                          ),
                        Positioned(
                          left: 16,
                          right: 16,
                          bottom: 16,
                          child: SafeArea(
                            top: false,
                            child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: context.pcSurface.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: context.pcBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.chevron_left_rounded),
                                    onPressed: _currentPage > 1
                                        ? () => _goToPage(_currentPage - 1)
                                        : null,
                                  ),
                                  InkWell(
                                    onTap: () => _jumpToPageDialog(l10n),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      child: Text(
                                        '$_currentPage / ${_totalPages > 0 ? _totalPages : "-"}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(Icons.chevron_right_rounded),
                                    onPressed: (_totalPages > 0 &&
                                            _currentPage < _totalPages)
                                        ? () => _goToPage(_currentPage + 1)
                                        : null,
                                  ),
                                  if (_pinchController != null) ...[
                                    const SizedBox(width: 6),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.zoom_out_rounded,
                                          size: 20),
                                      onPressed: () => _zoomBy(0.85),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.zoom_in_rounded,
                                          size: 20),
                                      onPressed: () => _zoomBy(1.2),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            ),
                          ),
                        ),
                      ],
                    ),
    );
  }

  Future<void> _jumpToPageDialog(AppLocalizations l10n) async {
    final page = await showDialog<int>(
      context: context,
      builder: (_) => _JumpToPageDialog(
        l10n: l10n,
        initialPage: _currentPage,
      ),
    );
    if (page != null && page >= 1 && (_totalPages == 0 || page <= _totalPages)) {
      await _goToPage(page);
    }
  }

  void _showBookmarksSheet(AppLocalizations l10n) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.tr('bookmarks'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            if (_bookmarks.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(l10n.tr('noData')),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _bookmarks.map((p) {
                  return ActionChip(
                    avatar: const Icon(Icons.bookmark_rounded,
                        size: 16, color: AppColors.gold),
                    label: Text('${l10n.tr('pageOf')} $p'),
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      _goToPage(p);
                    },
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  void _showFileInfo(AppLocalizations l10n) {
    final doc = widget.document;
    final kb = (doc.fileSizeBytes / 1024).toStringAsFixed(1);
    showDialog<void>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: Text(l10n.tr('fileInfo')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${l10n.tr('resourceTitle')}: ${doc.title}'),
            const SizedBox(height: 6),
            Text('${l10n.tr('category')}: ${l10n.documentCategoryLabel(doc.category)}'),
            const SizedBox(height: 6),
            Text('${l10n.tr('fileSize')}: $kb ${l10n.tr('unitKb')}'),
            const SizedBox(height: 6),
            Text('${l10n.tr('dateAdded')}: ${DateFormatter.formatDateTime(doc.createdAt, l10n)}'),
            const SizedBox(height: 6),
            Text(
              l10n.tr('pdfSearchNote'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: Text(l10n.tr('close')),
          ),
        ],
      ),
    );
  }
}

class _JumpToPageDialog extends StatefulWidget {
  const _JumpToPageDialog({
    required this.l10n,
    required this.initialPage,
  });

  final AppLocalizations l10n;
  final int initialPage;

  @override
  State<_JumpToPageDialog> createState() => _JumpToPageDialogState();
}

class _JumpToPageDialogState extends State<_JumpToPageDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialPage.toString());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.l10n.tr('pageOf')),
      content: TextField(
        controller: _ctrl,
        keyboardType: TextInputType.number,
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.l10n.tr('cancel')),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, int.tryParse(_ctrl.text.trim())),
          child: Text(widget.l10n.tr('confirm')),
        ),
      ],
    );
  }
}
