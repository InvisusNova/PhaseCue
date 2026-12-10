import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/exam_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/responsive_layout.dart';
import '../../core/utils/url_validator.dart';
import '../../data/models/exam_resource.dart';
import '../../state/phasecue_store.dart';

/// Modal form for creating or editing an Official Link & Resource entry.
Future<ExamResource?> showResourceLinkDialog(
  BuildContext context, {
  required String examId,
  String? initialStageId,
  ExamResource? existing,
}) async {
  return showDialog<ExamResource>(
    context: context,
    builder: (ctx) => _ResourceLinkDialog(
      examId: examId,
      initialStageId: initialStageId,
      existing: existing,
    ),
  );
}

class _ResourceLinkDialog extends StatefulWidget {
  const _ResourceLinkDialog({
    required this.examId,
    this.initialStageId,
    this.existing,
  });

  final String examId;
  final String? initialStageId;
  final ExamResource? existing;

  @override
  State<_ResourceLinkDialog> createState() => _ResourceLinkDialogState();
}

class _ResourceLinkDialogState extends State<_ResourceLinkDialog> {
  final _formKey = GlobalKey<FormState>();
  final _uuid = const Uuid();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _notesCtrl;
  late String _examId;
  String? _stageId;
  late String _resourceType;
  late bool _isFavorite;
  ResourceProvider _detectedProvider = ResourceProvider.otherHttps;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _examId = e?.examId ?? widget.examId;
    _stageId = e?.stageId ?? widget.initialStageId;
    _resourceType = e?.resourceType ?? ExamConstants.resourceTypes.first;
    _isFavorite = e?.isFavorite ?? false;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _urlCtrl = TextEditingController(text: e?.url ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _notesCtrl = TextEditingController(text: e?.personalNotes ?? '');
    if (_urlCtrl.text.isNotEmpty) {
      _detectedProvider = UrlValidator.validate(_urlCtrl.text).provider;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _urlCtrl.dispose();
    _descCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final stages = store.stagesForExam(_examId);

    return AlertDialog(
      title: Text(
        widget.existing == null
            ? l10n.tr('addResourceLink')
            : l10n.tr('editResourceLink'),
      ),
      content: SizedBox(
        width: ResponsiveLayout.dialogWidth(context, max: 460),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _titleCtrl,
                  decoration: InputDecoration(
                    labelText: '${l10n.tr('resourceTitle')} *',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.tr('resourceTitle')
                      : null,
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _resourceType,
                  isExpanded: true,
                  decoration:
                      InputDecoration(labelText: l10n.tr('resourceType')),
                  items: ExamConstants.resourceTypes
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(l10n.resourceTypeLabel(t)),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _resourceType = v ?? _resourceType),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _urlCtrl,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: '${l10n.tr('resourceUrl')} *',
                    hintText: l10n.tr('resourceUrlHint'),
                  ),
                  onChanged: (v) {
                    final r = UrlValidator.validate(v);
                    if (r.isValid) {
                      setState(() => _detectedProvider = r.provider);
                    }
                  },
                  validator: (v) {
                    final r = UrlValidator.validate(v ?? '');
                    if (!r.isValid) return l10n.tr(r.errorKey ?? 'urlInvalid');
                    return null;
                  },
                ),
                const SizedBox(height: 6),
                if (UrlValidator.isCloudLink(_detectedProvider))
                  Text(
                    l10n.tr('driveAuthNotice'),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: context.pcGoldText,
                    ),
                  ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _examId,
                  isExpanded: true,
                  decoration:
                      InputDecoration(labelText: l10n.tr('relatedExam')),
                  items: store.exams
                      .map((ex) => DropdownMenuItem(
                            value: ex.id,
                            child: Text(ex.name,
                                overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _examId = v;
                        _stageId = null;
                      });
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: stages.any((s) => s.id == _stageId)
                      ? _stageId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                      labelText: l10n.tr('relatedStageOptional')),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(l10n.tr('optional')),
                    ),
                    ...stages.map((s) => DropdownMenuItem<String?>(
                          value: s.id,
                          child: Text(s.title),
                        )),
                  ],
                  onChanged: (v) => setState(() => _stageId = v),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _descCtrl,
                  decoration:
                      InputDecoration(labelText: l10n.tr('descriptionLabel')),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration:
                      InputDecoration(labelText: l10n.tr('personalNotes')),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.tr('markFavorite')),
                  value: _isFavorite,
                  onChanged: (v) => setState(() => _isFavorite = v),
                ),
              ],
            ),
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
            if (!_formKey.currentState!.validate()) return;
            final res = UrlValidator.validate(_urlCtrl.text);
            final item = ExamResource(
              id: widget.existing?.id ?? _uuid.v4(),
              examId: _examId,
              stageId: _stageId,
              title: _titleCtrl.text.trim(),
              resourceType: _resourceType,
              sourceProvider: res.provider.name,
              url: res.normalizedUrl,
              description: _descCtrl.text.trim(),
              personalNotes: _notesCtrl.text.trim(),
              availabilityStatus: widget.existing?.hasOfflineCopy == true
                  ? widget.existing!.availabilityStatus
                  : 'onlineLink',
              localFilePath: widget.existing?.localFilePath,
              localDocumentId: widget.existing?.localDocumentId,
              isFavorite: _isFavorite,
              dateAdded: widget.existing?.dateAdded ?? DateTime.now(),
            );
            Navigator.pop(context, item);
          },
          child: Text(l10n.tr('save')),
        ),
      ],
    );
  }
}
