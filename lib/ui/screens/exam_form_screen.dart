import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/exam_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/responsive_layout.dart';
import '../../core/utils/url_validator.dart';
import '../../data/models/exam.dart';
import '../../data/models/exam_stage.dart';
import '../../state/phasecue_store.dart';
import '../widgets/stat_card.dart';

class ExamFormScreen extends StatefulWidget {
  const ExamFormScreen({
    super.key,
    this.existingExam,
    this.existingStages = const [],
    this.embeddedInShell = false,
    this.onSaved,
  });

  final Exam? existingExam;
  final List<ExamStage> existingStages;
  final bool embeddedInShell;
  final void Function(Exam saved)? onSaved;

  @override
  State<ExamFormScreen> createState() => _ExamFormScreenState();
}

class _ExamFormScreenState extends State<ExamFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _uuid = const Uuid();
  int _step = 0;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _orgCtrl;
  late final TextEditingController _deptCtrl;
  late final TextEditingController _customCatCtrl;
  late final TextEditingController _customTypeCtrl;
  late final TextEditingController _advtCtrl;
  late final TextEditingController _notifCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _websiteCtrl;
  late final TextEditingController _notifRefCtrl;
  late final TextEditingController _reportTimeCtrl;
  late final TextEditingController _examTimeCtrl;
  late final TextEditingController _venueCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _dateReasonCtrl;
  late final TextEditingController _dateNotesCtrl;

  String _category = ExamConstants.defaultCategories.first;
  bool _useCustomCategory = false;
  String _examType = ExamConstants.defaultExamTypes.first;
  bool _useCustomType = false;
  String _status = 'upcoming';
  String _priority = 'medium';
  bool _isOfficialDate = false;
  bool _isFavorite = false;
  bool _excludeFromTop5 = false;

  DateTime? _appStartDate;
  DateTime? _appLastDate;
  DateTime? _examDate;
  DateTime? _originalExamDate;

  late List<ExamStage> _stages;
  late List<MapEntry<String, String>> _customFields;
  bool _saving = false;

  bool get _isEditing => widget.existingExam != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existingExam;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _orgCtrl = TextEditingController(text: e?.organization ?? '');
    _deptCtrl = TextEditingController(text: e?.department ?? '');
    _advtCtrl = TextEditingController(text: e?.advtNumber ?? '');
    _notifCtrl = TextEditingController(text: e?.notificationNumber ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _websiteCtrl = TextEditingController(text: e?.officialWebsite ?? '');
    _notifRefCtrl =
        TextEditingController(text: e?.officialNotificationRef ?? '');
    _reportTimeCtrl = TextEditingController(text: e?.reportingTime ?? '');
    _examTimeCtrl = TextEditingController(text: e?.examTime ?? '');
    _venueCtrl = TextEditingController(text: e?.venue ?? '');
    _cityCtrl = TextEditingController(text: e?.city ?? '');
    _notesCtrl = TextEditingController(text: e?.personalNotes ?? '');
    _dateReasonCtrl = TextEditingController();
    _dateNotesCtrl = TextEditingController();

    if (e != null) {
      if (ExamConstants.defaultCategories.contains(e.category)) {
        _category = e.category;
        _customCatCtrl = TextEditingController();
      } else {
        _useCustomCategory = true;
        _customCatCtrl = TextEditingController(text: e.category);
      }
      if (ExamConstants.defaultExamTypes.contains(e.examType)) {
        _examType = e.examType;
        _customTypeCtrl = TextEditingController();
      } else {
        _useCustomType = true;
        _customTypeCtrl = TextEditingController(text: e.examType);
      }
      _status = e.status;
      _priority = e.priority;
      _isOfficialDate = e.isOfficialDate;
      _isFavorite = e.isFavorite;
      _excludeFromTop5 = e.excludeFromTop5;
      _appStartDate = e.appStartDate;
      _appLastDate = e.appLastDate;
      _examDate = e.examDate;
      _originalExamDate = e.examDate;
      _customFields = e.customFields.entries.toList();
      _stages = List<ExamStage>.from(widget.existingStages);
    } else {
      _customCatCtrl = TextEditingController();
      _customTypeCtrl = TextEditingController();
      _customFields = [];
      _stages = [];
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _orgCtrl,
      _deptCtrl,
      _customCatCtrl,
      _customTypeCtrl,
      _advtCtrl,
      _notifCtrl,
      _descCtrl,
      _websiteCtrl,
      _notifRefCtrl,
      _reportTimeCtrl,
      _examTimeCtrl,
      _venueCtrl,
      _cityCtrl,
      _notesCtrl,
      _dateReasonCtrl,
      _dateNotesCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(
    DateTime? current,
    ValueChanged<DateTime?> onPicked,
  ) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(2015),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      onPicked(picked);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      setState(() => _step = 0);
      return;
    }

    final store = context.read<PhaseCueStore>();
    final l10n = store.l10n;
    final webRaw = _websiteCtrl.text.trim();
    if (webRaw.isNotEmpty) {
      final res = UrlValidator.validate(webRaw);
      if (!res.isValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.tr(res.errorKey ?? 'urlInvalid'))),
        );
        setState(() => _step = 1);
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final resolvedCategory = _useCustomCategory &&
              _customCatCtrl.text.trim().isNotEmpty
          ? _customCatCtrl.text.trim()
          : _category;
      final resolvedType = _useCustomType &&
              _customTypeCtrl.text.trim().isNotEmpty
          ? _customTypeCtrl.text.trim()
          : _examType;

      if (_useCustomCategory && _customCatCtrl.text.trim().isNotEmpty) {
        await store.addCustomCategory(_customCatCtrl.text.trim());
      }

      final now = DateTime.now();
      final examId = widget.existingExam?.id ?? _uuid.v4();
      final customMap = <String, String>{};
      for (final entry in _customFields) {
        if (entry.key.trim().isNotEmpty) {
          customMap[entry.key.trim()] = entry.value.trim();
        }
      }

      final exam = Exam(
        id: examId,
        name: _nameCtrl.text.trim(),
        organization: _orgCtrl.text.trim(),
        department: _deptCtrl.text.trim(),
        category: resolvedCategory,
        examType: resolvedType,
        advtNumber: _advtCtrl.text.trim(),
        notificationNumber: _notifCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        officialWebsite: webRaw.isEmpty
            ? ''
            : UrlValidator.validate(webRaw).normalizedUrl,
        officialNotificationRef: _notifRefCtrl.text.trim(),
        appStartDate: _appStartDate,
        appLastDate: _appLastDate,
        examDate: _examDate,
        reportingTime: _reportTimeCtrl.text.trim(),
        examTime: _examTimeCtrl.text.trim(),
        venue: _venueCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        status: _status,
        priority: _priority,
        personalNotes: _notesCtrl.text.trim(),
        customFields: customMap,
        isOfficialDate: _isOfficialDate,
        isFavorite: _isFavorite,
        isArchived: widget.existingExam?.isArchived ?? false,
        excludeFromTop5: _excludeFromTop5,
        createdAt: widget.existingExam?.createdAt ?? now,
        updatedAt: now,
      );

      await store.saveExam(
        exam,
        stages: _stages,
        dateChangeReason: _dateReasonCtrl.text.trim(),
        dateChangeNotes: _dateNotesCtrl.text.trim(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.tr('examSaved'))),
      );
      if (widget.onSaved != null) {
        widget.onSaved!(exam);
      } else if (!widget.embeddedInShell) {
        Navigator.of(context).pop(exam);
      } else {
        // Reset form when embedded as a tab
        _nameCtrl.clear();
        _orgCtrl.clear();
        _deptCtrl.clear();
        _advtCtrl.clear();
        _notifCtrl.clear();
        _descCtrl.clear();
        _websiteCtrl.clear();
        _notesCtrl.clear();
        setState(() {
          _step = 0;
          _stages = [];
          _customFields = [];
          _appStartDate = null;
          _appLastDate = null;
          _examDate = null;
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PhaseCueStore>();
    final l10n = store.l10n;
    final allCategories = {
      ...ExamConstants.defaultCategories,
      ...store.settings.customCategories,
    }.toList();

    final stepLabels = [
      '1  ${l10n.tr('stepBasic')}',
      '2  ${l10n.tr('stepDates')}',
      '3  ${l10n.tr('stepStages')}',
      '4  ${l10n.tr('stepOther')}',
    ];

    final body = ResponsiveCenterBox(
      maxWidth: 880,
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                ResponsiveLayout.horizontalPadding(context),
                12,
                ResponsiveLayout.horizontalPadding(context),
                8,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(stepLabels.length, (i) {
                    final active = _step == i;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(stepLabels[i]),
                        selected: active,
                        selectedColor: AppColors.royalPurple,
                        labelStyle: TextStyle(
                          color: active ? AppColors.white : context.pcTextPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _step = i),
                      ),
                    );
                  }),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  ResponsiveLayout.horizontalPadding(context),
                  8,
                  ResponsiveLayout.horizontalPadding(context),
                  24,
                ),
                children: [
                  if (_step == 0) _buildBasicStep(l10n, allCategories),
                  if (_step == 1) _buildDatesStep(l10n),
                  if (_step == 2) _buildStagesStep(l10n),
                  if (_step == 3) _buildOtherStep(l10n),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              decoration: BoxDecoration(
                color: context.pcSurface,
                border: Border(top: BorderSide(color: context.pcBorder)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    if (_step > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text('← ${l10n.tr('previous')}'),
                        ),
                      ),
                    if (_step > 0) const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: _step < 3
                          ? GradientActionButton(
                              label: '${l10n.tr('next')} →',
                              onPressed: () {
                                if (_step == 0 &&
                                    _nameCtrl.text.trim().isEmpty) {
                                  _formKey.currentState?.validate();
                                  return;
                                }
                                setState(() => _step++);
                              },
                            )
                          : GradientActionButton(
                              label: _isEditing
                                  ? l10n.tr('updateExam')
                                  : l10n.tr('saveExam'),
                              icon: Icons.check_circle_outline_rounded,
                              onPressed: _saving ? null : _save,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.embeddedInShell) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? l10n.tr('editExamTitle') : l10n.tr('addExamTitle'),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(
              l10n.tr('save'),
              style: const TextStyle(
                color: AppColors.gold,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: body,
    );
  }

  Widget _buildBasicStep(dynamic l10n, List<String> categories) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _nameCtrl,
          decoration: InputDecoration(
            labelText: '${l10n.tr('examName')} *',
            hintText: l10n.tr('examNameHint'),
          ),
          validator: (v) => (v == null || v.trim().isEmpty)
              ? l10n.tr('examNameRequired')
              : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _orgCtrl,
          decoration: InputDecoration(
            labelText: l10n.tr('organizationLabel'),
            hintText: l10n.tr('organizationHint'),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _deptCtrl,
          decoration: InputDecoration(
            labelText: l10n.tr('departmentLabel'),
            hintText: l10n.tr('departmentHint'),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _useCustomCategory ? '__custom__' : _category,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.tr('examCategoryLabel')),
          items: [
            ...categories.map((c) => DropdownMenuItem(
                  value: c,
                  child: Text(c, overflow: TextOverflow.ellipsis),
                )),
            DropdownMenuItem(
              value: '__custom__',
              child: Text(
                '+ ${l10n.tr('customCategoryHint')}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          onChanged: (v) {
            setState(() {
              if (v == '__custom__') {
                _useCustomCategory = true;
              } else if (v != null) {
                _useCustomCategory = false;
                _category = v;
              }
            });
          },
        ),
        if (_useCustomCategory) ...[
          const SizedBox(height: 10),
          TextFormField(
            controller: _customCatCtrl,
            decoration: InputDecoration(
              labelText: l10n.tr('customCategoryHint'),
            ),
          ),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _useCustomType ? '__custom__' : _examType,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.tr('examTypeLabel')),
          items: [
            ...ExamConstants.defaultExamTypes.map((t) => DropdownMenuItem(
                  value: t,
                  child: Text(t, overflow: TextOverflow.ellipsis),
                )),
            DropdownMenuItem(
              value: '__custom__',
              child: Text(
                '+ ${l10n.tr('customTypeHint')}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          onChanged: (v) {
            setState(() {
              if (v == '__custom__') {
                _useCustomType = true;
              } else if (v != null) {
                _useCustomType = false;
                _examType = v;
              }
            });
          },
        ),
        if (_useCustomType) ...[
          const SizedBox(height: 10),
          TextFormField(
            controller: _customTypeCtrl,
            decoration: InputDecoration(labelText: l10n.tr('customTypeHint')),
          ),
        ],
        const SizedBox(height: 12),
        ResponsiveFieldPair(
          first: DropdownButtonFormField<String>(
            initialValue: _status,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.tr('status')),
            items: ExamConstants.examStatuses
                .map((s) => DropdownMenuItem(
                      value: s,
                      child: Text(l10n.statusLabel(s)),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _status = v ?? _status),
          ),
          second: DropdownButtonFormField<String>(
            initialValue: _priority,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.tr('priority')),
            items: ExamConstants.priorities
                .map((p) => DropdownMenuItem(
                      value: p,
                      child: Text(l10n.priorityLabel(p)),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _priority = v ?? _priority),
          ),
        ),
        const SizedBox(height: 12),
        ResponsiveFieldPair(
          first: TextFormField(
            controller: _advtCtrl,
            decoration: InputDecoration(
              labelText: l10n.tr('advtNumberLabel'),
            ),
          ),
          second: TextFormField(
            controller: _notifCtrl,
            decoration: InputDecoration(
              labelText: l10n.tr('notificationNumberLabel'),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _descCtrl,
          maxLines: 3,
          decoration: InputDecoration(labelText: l10n.tr('descriptionLabel')),
        ),
      ],
    );
  }

  Widget _buildDatesStep(dynamic l10n) {
    final dateChanged = _isEditing && _examDate != _originalExamDate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DateTile(
          label: l10n.tr('appStartDate'),
          value: _appStartDate,
          l10n: l10n,
          onPick: () =>
              _pickDate(_appStartDate, (d) => setState(() => _appStartDate = d)),
          onClear: () => setState(() => _appStartDate = null),
        ),
        const SizedBox(height: 10),
        _DateTile(
          label: l10n.tr('appLastDate'),
          value: _appLastDate,
          l10n: l10n,
          onPick: () =>
              _pickDate(_appLastDate, (d) => setState(() => _appLastDate = d)),
          onClear: () => setState(() => _appLastDate = null),
        ),
        const SizedBox(height: 10),
        _DateTile(
          label: l10n.tr('examDate'),
          value: _examDate,
          l10n: l10n,
          onPick: () =>
              _pickDate(_examDate, (d) => setState(() => _examDate = d)),
          onClear: () => setState(() => _examDate = null),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.tr('officialDateFlag')),
          value: _isOfficialDate,
          onChanged: (v) => setState(() => _isOfficialDate = v),
        ),
        if (dateChanged) ...[
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr('dateChangeDetected'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: context.pcGoldText,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _dateReasonCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.tr('dateChangeReason'),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _dateNotesCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.tr('dateChangeNotes'),
                  ),
                ),
              ],
            ),
          ),
        ],
        ResponsiveFieldPair(
          first: TextFormField(
            controller: _reportTimeCtrl,
            decoration: InputDecoration(
              labelText: l10n.tr('reportingTime'),
              hintText: '08:30 AM',
            ),
          ),
          second: TextFormField(
            controller: _examTimeCtrl,
            decoration: InputDecoration(
              labelText: l10n.tr('examTime'),
              hintText: '09:30 AM - 11:30 AM',
            ),
          ),
        ),
        const SizedBox(height: 12),
        ResponsiveFieldPair(
          first: TextFormField(
            controller: _venueCtrl,
            decoration: InputDecoration(labelText: l10n.tr('examVenue')),
          ),
          second: TextFormField(
            controller: _cityCtrl,
            decoration: InputDecoration(labelText: l10n.tr('examCity')),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _websiteCtrl,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: l10n.tr('officialWebsiteLabel'),
            hintText: 'https://...',
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _notifRefCtrl,
          decoration: InputDecoration(
            labelText: l10n.tr('officialNotifRefLabel'),
          ),
        ),
      ],
    );
  }

  Widget _buildStagesStep(dynamic l10n) {
    final examId = widget.existingExam?.id ?? 'pending';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () => _showTemplatePicker(l10n, examId),
              icon: const Icon(Icons.playlist_add_rounded, size: 18),
              label: Text(l10n.tr('addFromTemplates')),
            ),
            OutlinedButton.icon(
              onPressed: () => _addCustomStageDialog(l10n, examId),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.tr('customStage')),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_stages.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.pcCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.pcBorder),
            ),
            child: Text(
              l10n.tr('noStagesYet'),
              textAlign: TextAlign.center,
            ),
          )
        else
          ..._stages.asMap().entries.map((entry) {
            final idx = entry.key;
            final st = entry.value;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.royalPurple.withValues(alpha: 0.25),
                  child: Text('${idx + 1}'),
                ),
                title: Text(st.title),
                subtitle: Text(
                  [
                    DateFormatter.formatDate(st.stageDate, l10n),
                    if (st.stageTime.isNotEmpty) st.stageTime,
                  ].join(' • '),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                      onPressed: () => _pickDate(
                        st.stageDate,
                        (d) => setState(() {
                          _stages[idx] = st.copyWith(stageDate: d);
                        }),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 19, color: AppColors.cancelled),
                      onPressed: () => setState(() => _stages.removeAt(idx)),
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Future<void> _showTemplatePicker(dynamic l10n, String examId) async {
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
              children: ExamConstants.defaultStageTemplates.map((key) {
                final label = l10n.stageTemplateLabel(key);
                final checked = selected.contains(key);
                return CheckboxListTile(
                  value: checked,
                  title: Text(label),
                  onChanged: (v) {
                    setDlg(() {
                      if (v == true) {
                        selected.add(key);
                      } else {
                        selected.remove(key);
                      }
                    });
                  },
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
              onPressed: () {
                setState(() {
                  for (final k in selected) {
                    _stages.add(ExamStage(
                      id: _uuid.v4(),
                      examId: examId,
                      title: l10n.stageTemplateLabel(k),
                      stageOrder: _stages.length,
                      createdAt: DateTime.now(),
                    ));
                  }
                });
                Navigator.pop(ctx);
              },
              child: Text(l10n.tr('addStage')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addCustomStageDialog(dynamic l10n, String examId) async {
    final titleCtrl = TextEditingController();
    DateTime? date;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(l10n.tr('customStage')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(labelText: l10n.tr('stageTitle')),
              ),
              const SizedBox(height: 10),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.tr('stageDate')),
                subtitle: Text(DateFormatter.formatDate(date, l10n)),
                trailing: const Icon(Icons.calendar_month_rounded),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: date ?? DateTime.now(),
                    firstDate: DateTime(2015),
                    lastDate: DateTime(2040),
                  );
                  if (picked != null) setDlg(() => date = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.tr('cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                setState(() {
                  _stages.add(ExamStage(
                    id: _uuid.v4(),
                    examId: examId,
                    title: titleCtrl.text.trim(),
                    stageOrder: _stages.length,
                    stageDate: date,
                    createdAt: DateTime.now(),
                  ));
                });
                Navigator.pop(ctx);
              },
              child: Text(l10n.tr('save')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtherStep(dynamic l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.tr('markFavorite')),
          value: _isFavorite,
          onChanged: (v) => setState(() => _isFavorite = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.tr('excludeFromTop5')),
          value: _excludeFromTop5,
          onChanged: (v) => setState(() => _excludeFromTop5 = v),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: _notesCtrl,
          maxLines: 4,
          decoration: InputDecoration(labelText: l10n.tr('personalNotes')),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.tr('customFields'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _customFields.add(const MapEntry('', ''));
                });
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.tr('addCustomField')),
            ),
          ],
        ),
        ..._customFields.asMap().entries.map((entry) {
          final i = entry.key;
          final kv = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ResponsiveFieldPair(
                    breakpoint: 420,
                    spacing: 8,
                    first: TextFormField(
                      initialValue: kv.key,
                      decoration:
                          InputDecoration(labelText: l10n.tr('fieldLabel')),
                      onChanged: (v) =>
                          _customFields[i] = MapEntry(v, _customFields[i].value),
                    ),
                    second: TextFormField(
                      initialValue: kv.value,
                      decoration:
                          InputDecoration(labelText: l10n.tr('fieldValue')),
                      onChanged: (v) =>
                          _customFields[i] = MapEntry(_customFields[i].key, v),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.cancelled),
                  onPressed: () => setState(() => _customFields.removeAt(i)),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.value,
    required this.l10n,
    required this.onPick,
    required this.onClear,
  });

  final String label;
  final DateTime? value;
  final dynamic l10n;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.pcCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: context.pcBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text(label, style: const TextStyle(fontSize: 13)),
        subtitle: Text(
          DateFormatter.formatDate(value, l10n),
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: value != null ? context.pcTextPrimary : context.pcTextSecondary,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (value != null)
              IconButton(
                tooltip: l10n.tr('clearDate'),
                icon: const Icon(Icons.clear_rounded, size: 18),
                onPressed: onClear,
              ),
            IconButton(
              tooltip: l10n.tr('pickDate'),
              icon: const Icon(Icons.calendar_month_rounded,
                  color: AppColors.electricViolet),
              onPressed: onPick,
            ),
          ],
        ),
        onTap: onPick,
      ),
    );
  }
}
