import 'package:flutter/material.dart';

import '../data/repository.dart';
import 'components.dart';
import 'document_editor.dart';
import 'document_rules.dart';

class DocumentDetail extends StatefulWidget {
  const DocumentDetail({
    super.key,
    required this.repository,
    required this.initialDocument,
    required this.session,
    required this.onChanged,
    required this.onDeleted,
    required this.onExpired,
  });

  final DeanFlowRepository repository;
  final DeanDocument initialDocument;
  final UserSession session;
  final ValueChanged<DeanDocument> onChanged;
  final ValueChanged<int> onDeleted;
  final VoidCallback onExpired;

  @override
  State<DocumentDetail> createState() => _DocumentDetailState();
}

class _DocumentDetailState extends State<DocumentDetail> {
  late DeanDocument _document;
  bool _loading = true;
  bool _deleting = false;
  bool _saved = false;
  DeanFlowException? _readError;
  String? _deleteError;

  @override
  void initState() {
    super.initState();
    _document = widget.initialDocument;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _readError = null;
    });
    try {
      final document = await widget.repository.getDocument(_document.id);
      if (mounted) setState(() => _document = document);
    } on DeanFlowException catch (error) {
      if (!mounted) return;
      if (error.kind == DeanFlowErrorKind.unauthorized) {
        widget.onExpired();
      } else {
        setState(() => _readError = error);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final edited = await Navigator.of(context).push<DeanDocument>(
      MaterialPageRoute(
        builder: (context) => DocumentEditor(
          repository: widget.repository,
          document: _document,
          onExpired: widget.onExpired,
        ),
      ),
    );
    if (!mounted || edited == null) return;
    setState(() {
      _document = edited;
      _deleteError = null;
      _saved = true;
    });
    widget.onChanged(edited);
  }

  Future<void> _delete() async {
    if (_deleting || !widget.session.isAdmin) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline, color: errorColor),
        title: const Text('Құжатты өшіру?'),
        content: Text('«${_document.title}» құжаты тізілімнен өшіріледі.'),
        actions: [
          TextButton(
            key: const ValueKey('cancel-delete'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Бас тарту'),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete'),
            style: FilledButton.styleFrom(backgroundColor: errorColor),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Өшіру'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() {
      _deleting = true;
      _deleteError = null;
      _saved = false;
    });
    try {
      await widget.repository.deleteDocument(_document.id);
      if (!mounted) return;
      widget.onDeleted(_document.id);
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('Құжат өшірілді.')));
    } on DeanFlowException catch (error) {
      if (!mounted) return;
      if (error.kind == DeanFlowErrorKind.unauthorized) {
        widget.onExpired();
      } else {
        setState(() => _deleteError = error.message);
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final error = _readError;
    final document = _document;
    final canChange = !_loading && !_deleting && error == null;
    return PopScope<void>(
      canPop: !_deleting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Құжат карточкасы')),
        body: PageContent(
          children: [
            if (_loading) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],
            if (_saved) ...[
              Semantics(
                liveRegion: true,
                child: const Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: successColor,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Өзгерістер сақталды.',
                        style: TextStyle(color: successColor),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (error != null) ...[
              StatePanel(
                icon: error.kind == DeanFlowErrorKind.network
                    ? Icons.cloud_off_outlined
                    : Icons.error_outline,
                title: 'Құжатты жаңарту мүмкін болмады',
                description: error.message,
                action: OutlinedButton(
                  onPressed: _load,
                  child: const Text('Қайта жүктеу'),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (error?.kind != DeanFlowErrorKind.notFound) ...[
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ColorIcon(Icons.description_outlined, size: 48),
                    const SizedBox(height: 13),
                    Text(
                      document.registrationNumber,
                      style: text.bodySmall?.copyWith(color: brandDark),
                    ),
                    const SizedBox(height: 5),
                    Text(document.title, style: text.headlineMedium),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusPill(document.status, code: document.statusCode),
                        Text(document.priority, style: text.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Құжат деректері', style: text.titleLarge),
                    const SizedBox(height: 10),
                    _DetailLine('Құжат түрі', document.documentType),
                    _DetailLine('Бағыт', document.direction),
                    _DetailLine(
                      'Бөлім',
                      document.department ?? 'Көрсетілмеген',
                    ),
                    _DetailLine(
                      'Тіркелген күні',
                      documentDate(document.createdAt.toLocal()),
                    ),
                    _DetailLine(
                      'Орындалу мерзімі',
                      document.deadline == null
                          ? 'Көрсетілмеген'
                          : documentDate(document.deadline!),
                    ),
                    if (document.description != null &&
                        document.description!.trim().isNotEmpty) ...[
                      const Divider(height: 23),
                      Text('Сипаттама', style: text.titleMedium),
                      const SizedBox(height: 6),
                      Text(document.description!),
                    ],
                  ],
                ),
              ),
              if (_deleteError != null) ...[
                const SizedBox(height: 12),
                ErrorMessage(_deleteError!),
              ],
              const SizedBox(height: 14),
              FilledButton.icon(
                key: const ValueKey('edit-document'),
                onPressed: canChange ? _edit : null,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Өңдеу'),
              ),
              if (widget.session.isAdmin) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const ValueKey('delete-document'),
                  onPressed: canChange ? _delete : null,
                  style: OutlinedButton.styleFrom(foregroundColor: errorColor),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(_deleting ? 'Өшіру орындалуда…' : 'Өшіру'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
