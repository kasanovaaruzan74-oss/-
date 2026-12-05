import 'package:flutter/material.dart';

import '../data/repository.dart';
import 'components.dart';
import 'document_rules.dart';

class DocumentEditor extends StatefulWidget {
  const DocumentEditor({
    super.key,
    required this.repository,
    required this.onExpired,
    this.document,
  });

  final DeanFlowRepository repository;
  final VoidCallback onExpired;
  final DeanDocument? document;

  @override
  State<DocumentEditor> createState() => _DocumentEditorState();
}

class _DocumentEditorState extends State<DocumentEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  DocumentLookups? _lookups;
  int? _typeId;
  int? _statusId;
  int? _departmentId;
  late String _direction;
  late String _priority;
  DateTime? _deadline;
  String? _error;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final document = widget.document;
    _title = TextEditingController(text: document?.title);
    _description = TextEditingController(text: document?.description);
    _typeId = document?.documentTypeId;
    _statusId = document?.statusId;
    _departmentId = document?.departmentId;
    _direction = document?.direction ?? 'Ішкі';
    _priority = document?.priority ?? 'Қалыпты';
    _deadline = document?.deadline;
    _loadLookups();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _loadLookups() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final lookups = await widget.repository.getLookups();
      if (!mounted) return;
      if (lookups.types.isEmpty || lookups.statuses.isEmpty) {
        setState(
          () => _error = 'Құжат түрлері немесе мәртебелері қолжетімсіз.',
        );
        return;
      }
      final registered = lookups.statuses.where(
        (value) => value.code == 'registered',
      );
      setState(() {
        _lookups = lookups;
        _typeId ??= lookups.types.first.id;
        _statusId ??= registered.firstOrNull?.id ?? lookups.statuses.first.id;
      });
    } on DeanFlowException catch (error) {
      _handleError(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _handleError(DeanFlowException error) {
    if (!mounted) return;
    if (error.kind == DeanFlowErrorKind.unauthorized) {
      widget.onExpired();
    } else {
      setState(() => _error = error.message);
    }
  }

  Future<void> _pickDate() async {
    final current = _deadline ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: current.year < 1900 ? DateTime(current.year) : DateTime(1900),
      lastDate: current.year > 2200
          ? DateTime(current.year, 12, 31)
          : DateTime(2200, 12, 31),
      helpText: 'Орындалу мерзімін таңдаңыз',
      cancelText: 'Бас тарту',
      confirmText: 'Таңдау',
    );
    if (mounted && picked != null) setState(() => _deadline = picked);
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final description = _description.text.trim();
    final draft = DocumentDraft(
      title: _title.text.trim(),
      description: description.isEmpty ? null : description,
      documentTypeId: _typeId!,
      statusId: _statusId!,
      departmentId: _departmentId,
      direction: _direction,
      priority: _priority,
      deadline: _deadline,
    );
    try {
      final previous = widget.document;
      final saved = previous == null
          ? await widget.repository.createDocument(draft)
          : await widget.repository.updateDocument(previous.id, draft);
      if (mounted) Navigator.of(context).pop(saved);
    } on DeanFlowException catch (error) {
      _handleError(error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<LookupItem> _includeCurrent(
    List<LookupItem> items,
    int? id,
    String? label,
  ) {
    if (id == null || items.any((item) => item.id == id)) return items;
    return [...items, LookupItem(id: id, name: label ?? '#$id')];
  }

  @override
  Widget build(BuildContext context) {
    final document = widget.document;
    final heading = document == null ? 'Құжат тіркеу' : 'Құжатты өңдеу';
    final lookups = _lookups;
    return PopScope<DeanDocument>(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(heading)),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : PageContent(
                children: [
                  if (lookups == null)
                    StatePanel(
                      icon: Icons.error_outline,
                      title: 'Анықтамалықтар ашылмады',
                      description: _error ?? 'Қайта жүктеп көріңіз.',
                      action: OutlinedButton(
                        onPressed: _loadLookups,
                        child: const Text('Қайта жүктеу'),
                      ),
                    )
                  else
                    Panel(
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SectionHeading(
                              'Құжат туралы',
                              subtitle:
                                  document?.registrationNumber ??
                                  'Тіркеу нөмірі сақтағанда беріледі.',
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const ValueKey('editor-title'),
                              controller: _title,
                              validator: validateTitle,
                              enabled: !_saving,
                              textCapitalization: TextCapitalization.sentences,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Құжат атауы *',
                              ),
                            ),
                            const SizedBox(height: 12),
                            _LookupField(
                              key: const ValueKey('editor-type'),
                              label: 'Құжат түрі *',
                              options: _includeCurrent(
                                lookups.types,
                                _typeId,
                                document?.documentType,
                              ),
                              initialValue: _typeId,
                              enabled: !_saving,
                              onChanged: (value) => _typeId = value,
                            ),
                            const SizedBox(height: 12),
                            _LookupField(
                              key: const ValueKey('editor-status'),
                              label: 'Мәртебе *',
                              options: _includeCurrent(
                                lookups.statuses,
                                _statusId,
                                document?.status,
                              ),
                              initialValue: _statusId,
                              enabled: !_saving,
                              onChanged: (value) => _statusId = value,
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              key: const ValueKey('editor-direction'),
                              initialValue: _direction,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Бағыт',
                              ),
                              items: [
                                for (final direction in {
                                  ...directionOptions,
                                  _direction,
                                })
                                  DropdownMenuItem(
                                    value: direction,
                                    child: Text(direction),
                                  ),
                              ],
                              onChanged: _saving
                                  ? null
                                  : (value) => _direction = value!,
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              key: const ValueKey('editor-priority'),
                              initialValue: _priority,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Басымдық',
                              ),
                              items: [
                                for (final priority in {
                                  ...priorityOptions,
                                  _priority,
                                })
                                  DropdownMenuItem(
                                    value: priority,
                                    child: Text(priority),
                                  ),
                              ],
                              onChanged: _saving
                                  ? null
                                  : (value) => _priority = value!,
                            ),
                            const SizedBox(height: 12),
                            _LookupField(
                              key: const ValueKey('editor-department'),
                              label: 'Бөлім',
                              options: _includeCurrent(
                                lookups.departments,
                                _departmentId,
                                document?.department,
                              ),
                              initialValue: _departmentId,
                              requiredField: false,
                              enabled: !_saving,
                              onChanged: (value) => _departmentId = value,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    key: const ValueKey('editor-date'),
                                    onPressed: _saving ? null : _pickDate,
                                    icon: const Icon(Icons.event_outlined),
                                    label: Text(
                                      _deadline == null
                                          ? 'Орындалу мерзімі'
                                          : documentDate(_deadline!),
                                    ),
                                  ),
                                ),
                                if (_deadline != null)
                                  IconButton(
                                    tooltip: 'Мерзімді тазарту',
                                    onPressed: _saving
                                        ? null
                                        : () =>
                                              setState(() => _deadline = null),
                                    icon: const Icon(Icons.close),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const ValueKey('editor-description'),
                              controller: _description,
                              validator: validateDescription,
                              enabled: !_saving,
                              textCapitalization: TextCapitalization.sentences,
                              minLines: 3,
                              maxLines: 5,
                              decoration: const InputDecoration(
                                labelText: 'Сипаттама',
                                alignLabelWithHint: true,
                              ),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              ErrorMessage(_error!),
                            ],
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              key: const ValueKey('editor-save'),
                              onPressed: _saving ? null : _save,
                              icon: _saving
                                  ? const SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.check),
                              label: const Text('Сақтау'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _LookupField extends StatelessWidget {
  const _LookupField({
    super.key,
    required this.label,
    required this.options,
    required this.initialValue,
    required this.enabled,
    required this.onChanged,
    this.requiredField = true,
  });

  final String label;
  final List<LookupItem> options;
  final int? initialValue;
  final bool enabled;
  final bool requiredField;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      initialValue: initialValue ?? (requiredField ? null : 0),
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      validator: requiredField
          ? (value) => value == null ? 'Мәнді таңдаңыз.' : null
          : null,
      items: [
        if (!requiredField)
          const DropdownMenuItem(value: 0, child: Text('Көрсетілмеген')),
        for (final option in options)
          DropdownMenuItem(
            value: option.id,
            child: Text(
              option.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: enabled
          ? (value) => onChanged(value == 0 ? null : value)
          : null,
    );
  }
}
