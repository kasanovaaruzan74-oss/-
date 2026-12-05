import 'package:flutter/material.dart';

import '../data/repository.dart';
import 'components.dart';
import 'document_rules.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.session,
    required this.documents,
    required this.loading,
    required this.readError,
    required this.onRefresh,
    required this.onAdd,
    required this.onDocument,
    required this.onRegistry,
  });

  final UserSession session;
  final List<DeanDocument> documents;
  final bool loading;
  final DeanFlowException? readError;
  final Future<void> Function() onRefresh;
  final VoidCallback onAdd;
  final ValueChanged<DeanDocument> onDocument;
  final VoidCallback onRegistry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final recent = findDocuments(documents).take(3);
    final activeCount = documents.where((document) {
      return !document.isArchived && document.completedAt == null;
    }).length;
    final date = DateTime.now();
    final firstName = session.fullName.trim().split(RegExp(r'\s+')).first;
    final greeting = date.hour < 12
        ? 'Қайырлы таң'
        : date.hour < 18
        ? 'Қайырлы күн'
        : 'Қайырлы кеш';
    return PageContent(
      onRefresh: onRefresh,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: borderColor),
            gradient: const LinearGradient(
              colors: [Colors.white, Color(0xFFF1ECFA)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(17, 18, 17, 17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: brandColor,
                  ),
                  const SizedBox(width: 8),
                  Text(documentDate(date), style: text.bodySmall),
                ],
              ),
              const SizedBox(height: 8),
              Text('$greeting, $firstName', style: text.headlineMedium),
              const SizedBox(height: 5),
              Text(
                'Құжаттар мен жұмыс барысын бір жерден бақылаңыз.',
                style: text.bodySmall,
              ),
              const SizedBox(height: 15),
              FilledButton.icon(
                key: const ValueKey('add-document'),
                onPressed: onAdd,
                icon: const Icon(Icons.add, size: 19),
                label: const Text('Құжат тіркеу'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        if (loading) const LinearProgressIndicator(),
        if (readError != null) ...[
          _ReadFailure(error: readError!, onRefresh: onRefresh),
          const SizedBox(height: 15),
        ],
        if (!loading && (readError == null || documents.isNotEmpty))
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'Барлық құжат',
                  value: documents.length,
                  icon: Icons.folder_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Metric(
                  label: 'Белсенді құжат',
                  value: activeCount,
                  icon: Icons.schedule_outlined,
                ),
              ),
            ],
          ),
        const SizedBox(height: 18),
        SectionHeading(
          'Соңғы құжаттар',
          action: TextButton(
            onPressed: onRegistry,
            child: const Text('Барлығы'),
          ),
        ),
        if (!loading && readError == null && recent.isEmpty)
          const StatePanel(
            icon: Icons.folder_open_outlined,
            title: 'Тізілім бос',
            description: 'Тіркелген құжаттар осы жерде көрсетіледі.',
          ),
        for (final document in recent)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: DocumentCard(
              document: document,
              onOpen: () => onDocument(document),
            ),
          ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ColorIcon(icon, size: 33),
          const SizedBox(height: 8),
          Text(value.toString(), style: text.headlineMedium),
          const SizedBox(height: 3),
          Text(label, style: text.bodySmall),
        ],
      ),
    );
  }
}

class RegistryPage extends StatefulWidget {
  const RegistryPage({
    super.key,
    required this.documents,
    required this.loading,
    required this.readError,
    required this.onRefresh,
    required this.onAdd,
    required this.onDocument,
  });

  final List<DeanDocument> documents;
  final bool loading;
  final DeanFlowException? readError;
  final Future<void> Function() onRefresh;
  final VoidCallback onAdd;
  final ValueChanged<DeanDocument> onDocument;

  @override
  State<RegistryPage> createState() => _RegistryPageState();
}

class _RegistryPageState extends State<RegistryPage> {
  final _search = TextEditingController();
  String? _direction;
  DocumentSort _sort = DocumentSort.newest;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _resetFilters() {
    setState(() {
      _search.clear();
      _direction = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = findDocuments(
      widget.documents,
      query: _search.text,
      sort: _sort,
      direction: _direction,
    );
    final hasFilter = _search.text.trim().isNotEmpty || _direction != null;
    return PageContent(
      onRefresh: widget.onRefresh,
      children: [
        SectionHeading(
          'Құжаттар',
          subtitle: 'Іздеу, сүзу және құжаттарды тіркеу',
          action: IconButton.filled(
            key: const ValueKey('add-document'),
            tooltip: 'Құжат тіркеу',
            onPressed: widget.onAdd,
            icon: const Icon(Icons.add),
            style: IconButton.styleFrom(
              minimumSize: const Size.square(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('document-search'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'Құжат іздеу',
            hintText: 'Атауы немесе тіркеу нөмірі',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Іздеуді тазарту',
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        const SizedBox(height: 9),
        Wrap(
          spacing: 7,
          children: [
            ChoiceChip(
              label: const Text('Барлығы'),
              selected: _direction == null,
              onSelected: (_) => setState(() => _direction = null),
              showCheckmark: false,
            ),
            for (final direction in directionOptions)
              ChoiceChip(
                label: Text(direction),
                selected: _direction == direction,
                onSelected: (selected) =>
                    setState(() => _direction = selected ? direction : null),
                showCheckmark: false,
              ),
          ],
        ),
        if (widget.loading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (widget.readError != null) ...[
          const SizedBox(height: 12),
          _ReadFailure(error: widget.readError!, onRefresh: widget.onRefresh),
        ],
        if (!widget.loading &&
            (widget.readError == null || widget.documents.isNotEmpty)) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  '${filtered.length} құжат',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              PopupMenuButton<DocumentSort>(
                key: const ValueKey('document-sort'),
                tooltip: 'Сұрыптау',
                initialValue: _sort,
                onSelected: (value) => setState(() => _sort = value),
                itemBuilder: (context) => [
                  for (final sort in DocumentSort.values)
                    PopupMenuItem(value: sort, child: Text(sort.label)),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.sort, size: 19, color: brandColor),
                      const SizedBox(width: 6),
                      Text(
                        _sort.label,
                        style: const TextStyle(
                          color: brandDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (filtered.isEmpty)
            StatePanel(
              icon: hasFilter ? Icons.search_off : Icons.folder_open_outlined,
              title: hasFilter ? 'Сәйкес құжат табылмады' : 'Тізілім бос',
              description: hasFilter
                  ? 'Іздеу мәтінін немесе бағыт сүзгісін өзгертіңіз.'
                  : 'Жаңа құжат тіркеп, тізілімді толтырыңыз.',
              action: hasFilter
                  ? OutlinedButton(
                      onPressed: _resetFilters,
                      child: const Text('Сүзгілерді тазарту'),
                    )
                  : null,
            ),
        ],
        for (final document in filtered)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: DocumentCard(
              key: ValueKey('document-${document.id}'),
              document: document,
              onOpen: () => widget.onDocument(document),
            ),
          ),
      ],
    );
  }
}

class DocumentCard extends StatelessWidget {
  const DocumentCard({super.key, required this.document, required this.onOpen});

  final DeanDocument document;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Panel(
      onTap: onOpen,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ColorIcon(Icons.description_outlined),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  document.registrationNumber,
                  style: text.bodySmall?.copyWith(color: brandDark),
                ),
                const SizedBox(height: 4),
                Text(document.title, style: text.titleMedium),
                const SizedBox(height: 5),
                Text(
                  '${document.documentType} · ${document.direction}',
                  style: text.bodySmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusPill(document.status, code: document.statusCode),
                    if (document.deadline != null)
                      Text(
                        documentDate(document.deadline!),
                        style: text.bodySmall,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          const Icon(Icons.chevron_right, color: secondaryInk, size: 20),
        ],
      ),
    );
  }
}

class _ReadFailure extends StatelessWidget {
  const _ReadFailure({required this.error, required this.onRefresh});

  final DeanFlowException error;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final network = error.kind == DeanFlowErrorKind.network;
    return StatePanel(
      icon: network ? Icons.cloud_off_outlined : Icons.error_outline,
      title: network ? 'Байланыс үзілді' : 'Құжаттарды жүктеу мүмкін болмады',
      description: error.message,
      action: OutlinedButton.icon(
        onPressed: onRefresh,
        icon: const Icon(Icons.refresh),
        label: const Text('Қайта жүктеу'),
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.session,
    required this.isDemo,
    required this.onSignOut,
  });

  final UserSession session;
  final bool isDemo;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return PageContent(
      children: [
        const SectionHeading('Профиль'),
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ColorIcon(Icons.person_outline, size: 52),
              const SizedBox(height: 12),
              Text(session.fullName, style: text.titleLarge),
              const SizedBox(height: 4),
              Text(session.email, style: text.bodyMedium),
              const SizedBox(height: 12),
              StatusPill(session.roleLabel),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Қолжетімді әрекеттер', style: text.titleMedium),
              const SizedBox(height: 8),
              const Text('Құжаттарды көру, тіркеу және өңдеу'),
              if (session.isAdmin) ...[
                const SizedBox(height: 5),
                const Text('Құжаттарды жою'),
              ],
              if (isDemo) ...[
                const SizedBox(height: 8),
                Text(
                  'Демо режимі. Өзгерістер осы құрылғыда сақталады.',
                  style: text.bodySmall,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          key: const ValueKey('sign-out'),
          onPressed: onSignOut,
          icon: const Icon(Icons.logout),
          label: const Text('Жүйеден шығу'),
        ),
      ],
    );
  }
}
