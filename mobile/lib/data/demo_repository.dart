import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'contract.dart';
import 'models.dart';

// These examples only unlock the local training dataset, never the API.
const demoAdminEmail = 'admin@demo.invalid';
const demoExecutorEmail = 'executor@demo.invalid';
const demoPassword = 'DeanFlowDemo2026';

class DemoDeanFlowRepository implements DeanFlowRepository {
  static const _storageKey = 'deanflow.demo.documents.v1';
  static Future<void> _pendingWrite = Future.value();
  UserSession? _user;

  @override
  bool get isDemo => true;

  @override
  Future<UserSession?> restoreSession() async => _user;

  @override
  Future<UserSession> signIn(String email, String password) async {
    final account = email.trim().toLowerCase();
    if (password != demoPassword || !_demoUsers.containsKey(account)) {
      throw const DeanFlowException(
        DeanFlowErrorKind.unauthorized,
        'Электрондық пошта немесе құпиясөз дұрыс емес.',
      );
    }
    final user = _demoUsers[account]!;
    _user = user;
    return user;
  }

  @override
  Future<void> signOut() async {
    _user = null;
  }

  @override
  Future<DocumentLookups> getLookups() async {
    _requireUser();
    return _demoLookups;
  }

  @override
  Future<List<DeanDocument>> listDocuments() async {
    _requireUser();
    return List.unmodifiable((await _readState()).documents);
  }

  @override
  Future<DeanDocument> getDocument(int id) async {
    final documents = await listDocuments();
    return documents[_documentIndex(documents, id)];
  }

  @override
  Future<DeanDocument> createDocument(DocumentDraft draft) async {
    final user = _requireUser();
    _validate(draft);
    return _write((state) {
      final id = state.nextId++;
      final now = DateTime.now().toUtc();
      final document = DeanDocument.fromJson({
        ...draft.toJson(),
        'document_id': id,
        'registration_number':
            'DF-${now.year}-${id.toString().padLeft(4, '0')}',
        'registered_at': now.toIso8601String(),
        'created_by_user_id': user.id,
      }, _demoLookups);
      state.documents.insert(0, document);
      return document;
    });
  }

  @override
  Future<DeanDocument> updateDocument(int id, DocumentDraft draft) async {
    _requireUser();
    _validate(draft);
    return _write((state) {
      final index = _documentIndex(state.documents, id);
      final document = DeanDocument.fromJson({
        ...state.documents[index].toJson(),
        ...draft.toJson(),
      }, _demoLookups);
      state.documents[index] = document;
      return document;
    });
  }

  @override
  Future<void> deleteDocument(int id) async {
    if (!_requireUser().isAdmin) {
      throw const DeanFlowException(
        DeanFlowErrorKind.forbidden,
        'Құжатты өшіруге әкімші рөлі қажет.',
      );
    }
    await _write<void>((state) {
      state.documents.removeAt(_documentIndex(state.documents, id));
    });
  }

  Future<_DemoState> _readState() async {
    final preferences = await SharedPreferences.getInstance();
    return _load(preferences);
  }

  Future<_DemoState> _load(SharedPreferences preferences) async {
    await preferences.reload();
    final source = preferences.getString(_storageKey);
    if (source == null) return _DemoState(5, _initialDocuments());

    try {
      final data = jsonDecode(source) as Map<String, dynamic>;
      final rows = data['documents'] as List<dynamic>;
      return _DemoState(data['nextId'] as int, [
        for (final row in rows)
          DeanDocument.fromJson(row as Map<String, dynamic>, _demoLookups),
      ]);
    } on FormatException {
      throw _storageError;
    } on TypeError {
      throw _storageError;
    }
  }

  Future<T> _write<T>(T Function(_DemoState) change) {
    // Serialize read-modify-write operations for the single local dataset.
    final result = _pendingWrite.then((_) async {
      final preferences = await SharedPreferences.getInstance();
      final state = await _load(preferences);
      final value = change(state);
      final saved = await preferences.setString(
        _storageKey,
        jsonEncode({
          'nextId': state.nextId,
          'documents': [
            for (final document in state.documents) document.toJson(),
          ],
        }),
      );
      if (!saved) throw _storageError;
      return value;
    });
    _pendingWrite = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  UserSession _requireUser() =>
      _user ??
      (throw const DeanFlowException(
        DeanFlowErrorKind.unauthorized,
        'Жүйеге қайта кіріңіз.',
      ));
}

class _DemoState {
  _DemoState(this.nextId, this.documents);

  int nextId;
  final List<DeanDocument> documents;
}

int _documentIndex(List<DeanDocument> documents, int id) {
  final position = documents.indexWhere((document) => document.id == id);
  if (position < 0) {
    throw const DeanFlowException(
      DeanFlowErrorKind.notFound,
      'Құжат табылмады.',
    );
  }
  return position;
}

void _validate(DocumentDraft draft) {
  final titleLength = draft.title.trim().runes.length;
  if (titleLength < 3 || titleLength > 250) {
    throw const DeanFlowException(
      DeanFlowErrorKind.validation,
      'Құжат атауы 3–250 таңбадан тұруы керек.',
    );
  }
  if ((draft.description?.trim().runes.length ?? 0) > 3000) {
    throw const DeanFlowException(
      DeanFlowErrorKind.validation,
      'Сипаттама 3000 таңбадан аспауы керек.',
    );
  }
  if (_demoLookups.type(draft.documentTypeId) == null ||
      _demoLookups.status(draft.statusId) == null ||
      (draft.departmentId != null &&
          _demoLookups.department(draft.departmentId) == null) ||
      !directionOptions.contains(draft.direction) ||
      !priorityOptions.contains(draft.priority)) {
    throw const DeanFlowException(
      DeanFlowErrorKind.validation,
      'Құжат түрі, мәртебесі және анықтамалық өрістерін тексеріңіз.',
    );
  }
}

const _storageError = DeanFlowException(
  DeanFlowErrorKind.server,
  'Жергілікті деректерді оқу немесе сақтау мүмкін болмады.',
);

const _demoUsers = {
  demoAdminEmail: UserSession(
    id: 3,
    fullName: 'Дана Әкімова',
    email: demoAdminEmail,
    roleName: 'Administrator',
  ),
  demoExecutorEmail: UserSession(
    id: 2,
    fullName: 'Ерлан Орындаев',
    email: demoExecutorEmail,
    roleName: 'Executor',
  ),
};

const _demoLookups = DocumentLookups(
  types: [
    LookupItem(id: 1, name: 'Студент өтініші', code: 'REQUEST'),
    LookupItem(id: 2, name: 'Қызметтік хат', code: 'MEMO'),
    LookupItem(id: 3, name: 'Бұйрық жобасы', code: 'ORDER'),
  ],
  statuses: [
    LookupItem(id: 1, name: 'Тіркелді', code: 'REGISTERED'),
    LookupItem(id: 2, name: 'Орындалуда', code: 'IN_PROGRESS'),
    LookupItem(id: 3, name: 'Келісуде', code: 'APPROVAL'),
    LookupItem(id: 4, name: 'Аяқталды', code: 'COMPLETED'),
  ],
  departments: [
    LookupItem(id: 1, name: 'Оқу бөлімі'),
    LookupItem(id: 2, name: 'Тіркеу бөлімі'),
    LookupItem(id: 3, name: 'Әкімшілік бөлім'),
  ],
);

List<DeanDocument> _initialDocuments() {
  final now = DateTime.now().toUtc();
  const documents = [
    ('Студенттің анықтама беру туралы өтініші', 1, 2, 2),
    ('Оқу кестесін нақтылау туралы қызметтік хат', 2, 3, 3),
    ('Академиялық демалыс туралы өтініш', 1, 1, 2),
    ('Емтихан комиссиясын бекіту жобасы', 3, 4, 3),
  ];

  return [
    for (final (index, (title, type, status, creator)) in documents.indexed)
      DeanDocument.fromJson({
        ...DocumentDraft(
          title: title,
          documentTypeId: type,
          statusId: status,
          departmentId: 1,
          priority: index == 0 ? 'Жоғары' : 'Қалыпты',
          description: 'Оқу мақсатындағы үлгі дерек.',
          deadline: now.add(Duration(days: 6 - index)),
        ).toJson(),
        'document_id': index + 1,
        'registration_number': 'DF-DEMO-000${index + 1}',
        'registered_at': now
            .subtract(Duration(days: index + 1))
            .toIso8601String(),
        'created_by_user_id': creator,
        'completed_at': status == 4 ? now.toIso8601String() : null,
      }, _demoLookups),
  ];
}
