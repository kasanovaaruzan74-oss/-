import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/repository.dart';
import 'presentation/components.dart';
import 'presentation/document_detail.dart';
import 'presentation/document_editor.dart';
import 'presentation/sign_in_screen.dart';
import 'presentation/workspace_pages.dart';

class DeanFlowApp extends StatelessWidget {
  const DeanFlowApp({super.key, required this.repository});

  final DeanFlowRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DeanFlow · UniDoc Space',
      debugShowCheckedModeBanner: false,
      theme: deanFlowTheme(),
      locale: const Locale('kk'),
      supportedLocales: const [Locale('kk'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: _SessionGate(repository: repository),
    );
  }
}

class _SessionGate extends StatefulWidget {
  const _SessionGate({required this.repository});

  final DeanFlowRepository repository;

  @override
  State<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<_SessionGate> {
  bool _restoring = true;
  UserSession? _session;
  String? _message;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final session = await widget.repository.restoreSession();
      if (mounted) setState(() => _session = session);
    } on DeanFlowException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  void _endSession([String? message]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      _session = null;
      _message = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final session = _session;
    if (session == null) {
      return SignInScreen(
        repository: widget.repository,
        initialMessage: _message,
        onSignedIn: (session) => setState(() {
          _session = session;
          _message = null;
        }),
      );
    }
    return _Workspace(
      repository: widget.repository,
      session: session,
      onSignedOut: _endSession,
      onExpired: () => _endSession('Сеанс аяқталды. Қайта кіріңіз.'),
    );
  }
}

class _Workspace extends StatefulWidget {
  const _Workspace({
    required this.repository,
    required this.session,
    required this.onSignedOut,
    required this.onExpired,
  });

  final DeanFlowRepository repository;
  final UserSession session;
  final ValueChanged<String?> onSignedOut;
  final VoidCallback onExpired;

  @override
  State<_Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<_Workspace> {
  int _tab = 0;
  bool _loading = true;
  bool _refreshing = false;
  bool _signingOut = false;
  List<DeanDocument> _documents = const [];
  DeanFlowException? _readError;
  int _documentRevision = 0;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    final startedRevision = _documentRevision;
    _refreshing = true;
    setState(() {
      _loading = _documents.isEmpty;
      _readError = null;
    });
    try {
      final documents = await widget.repository.listDocuments();
      if (mounted && startedRevision == _documentRevision) {
        setState(() => _documents = documents);
      }
    } on DeanFlowException catch (error) {
      if (!mounted) return;
      if (error.kind == DeanFlowErrorKind.unauthorized) {
        widget.onExpired();
      } else {
        setState(() => _readError = error);
      }
    } finally {
      _refreshing = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  void _upsert(DeanDocument document) {
    setState(() {
      _documentRevision++;
      _documents = [
        for (final existing in _documents)
          if (existing.id != document.id) existing,
        document,
      ];
    });
  }

  void _remove(int id) {
    setState(() {
      _documentRevision++;
      _documents = _documents.where((document) => document.id != id).toList();
    });
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    String? message;
    try {
      await widget.repository.signOut();
    } on DeanFlowException {
      message = 'Құрылғыдан шықтыңыз. Сервердегі сеансты аяқтау расталмады.';
    }
    if (mounted) widget.onSignedOut(message);
  }

  void _open(DeanDocument document) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => DocumentDetail(
          repository: widget.repository,
          initialDocument: document,
          session: widget.session,
          onChanged: _upsert,
          onDeleted: _remove,
          onExpired: widget.onExpired,
        ),
      ),
    );
  }

  Future<void> _create() async {
    final document = await Navigator.of(context).push<DeanDocument>(
      MaterialPageRoute(
        builder: (context) => DocumentEditor(
          repository: widget.repository,
          onExpired: widget.onExpired,
        ),
      ),
    );
    if (!mounted || document == null) return;
    _upsert(document);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Құжат тіркелді.')));
  }

  @override
  Widget build(BuildContext context) {
    if (_signingOut) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 14),
              Text('Жүйеден шығу орындалуда…'),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: const DeanFlowBrand(showSubtitle: false, size: 36),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: borderColor),
        ),
        actions: [
          if (widget.repository.isDemo)
            const Padding(
              padding: EdgeInsetsDirectional.only(end: 16),
              child: Center(child: StatusPill('Демо')),
            ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          DashboardPage(
            session: widget.session,
            documents: _documents,
            loading: _loading,
            readError: _readError,
            onRefresh: _refresh,
            onAdd: _create,
            onDocument: _open,
            onRegistry: () => setState(() => _tab = 1),
          ),
          RegistryPage(
            documents: _documents,
            loading: _loading,
            readError: _readError,
            onRefresh: _refresh,
            onAdd: _create,
            onDocument: _open,
          ),
          ProfilePage(
            session: widget.session,
            isDemo: widget.repository.isDemo,
            onSignOut: _signOut,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            key: ValueKey('nav-home'),
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: brandColor),
            label: 'Басты бет',
          ),
          NavigationDestination(
            key: ValueKey('nav-documents'),
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder_rounded, color: brandColor),
            label: 'Құжаттар',
          ),
          NavigationDestination(
            key: ValueKey('nav-profile'),
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded, color: brandColor),
            label: 'Профиль',
          ),
        ],
      ),
    );
  }
}
