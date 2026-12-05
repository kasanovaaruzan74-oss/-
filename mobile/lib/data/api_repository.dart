import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'contract.dart';
import 'models.dart';

class ApiDeanFlowRepository implements DeanFlowRepository {
  ApiDeanFlowRepository({required Uri baseUrl, http.Client? client})
    : _baseUrl = baseUrl,
      _client = client ?? http.Client();

  final Uri _baseUrl;
  final http.Client _client;
  String? _token;
  UserSession? _user;
  DocumentLookups? _lookups;

  @override
  bool get isDemo => false;

  @override
  Future<UserSession?> restoreSession() async => _user;

  @override
  Future<UserSession> signIn(String email, String password) async {
    final configuration = await _request('GET', '/');
    if (_parse(() => _object(configuration)['auth_required']) != true) {
      throw const DeanFlowException(
        DeanFlowErrorKind.configuration,
        'API серверін AUTH_REQUIRED=true параметрімен іске қосыңыз.',
      );
    }

    final response = await _request(
      'POST',
      '/auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    final token = _parse(() => _object(response)['access_token'] as String);
    final profile = await _request('GET', '/auth/me', token: token);
    final user = _parse(() => UserSession.fromJson(_object(profile)));
    _lookups = null;
    _token = token;
    _user = user;
    return user;
  }

  @override
  Future<void> signOut() async {
    final token = _token;
    _clearSession();
    if (token != null) {
      try {
        await _request('POST', '/auth/logout', token: token);
      } on DeanFlowException catch (error) {
        if (error.kind != DeanFlowErrorKind.unauthorized) rethrow;
      }
    }
  }

  @override
  Future<DocumentLookups> getLookups() async {
    final token = _requireToken();
    final cached = _lookups;
    if (cached != null) return cached;
    final response = await _request('GET', '/documents/lookups', token: token);
    final lookups = _parse(() => DocumentLookups.fromJson(_object(response)));
    if (token == _token) _lookups = lookups;
    return lookups;
  }

  @override
  Future<List<DeanDocument>> listDocuments() async {
    final lookups = await getLookups();
    final response = await _request(
      'GET',
      '/documents',
      token: _requireToken(),
      query: {'limit': '200'},
    );
    return _parse(() {
      final rows = _body(response) as List<dynamic>;
      return [
        for (final row in rows)
          DeanDocument.fromJson(row as Map<String, dynamic>, lookups),
      ];
    });
  }

  @override
  Future<DeanDocument> getDocument(int id) =>
      _documentRequest('GET', '/documents/$id');

  @override
  Future<DeanDocument> createDocument(DocumentDraft draft) =>
      _documentRequest('POST', '/documents', draft: draft);

  @override
  Future<DeanDocument> updateDocument(int id, DocumentDraft draft) =>
      _documentRequest('PATCH', '/documents/$id', draft: draft);

  @override
  Future<void> deleteDocument(int id) async {
    await _request('DELETE', '/documents/$id', token: _requireToken());
  }

  Future<DeanDocument> _documentRequest(
    String method,
    String path, {
    DocumentDraft? draft,
  }) async {
    final lookups = await getLookups();
    final response = await _request(
      method,
      path,
      token: _requireToken(),
      body: draft?.toJson(),
    );
    return _parse(() => DeanDocument.fromJson(_object(response), lookups));
  }

  Future<http.Response> _request(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
    Map<String, String>? query,
  }) async {
    final request = http.Request(method, _endpoint(path, query))
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const DeanFlowException(
        DeanFlowErrorKind.network,
        'Сервер уақытында жауап бермеді. Байланысты тексеріп, қайталаңыз.',
      );
    } on http.ClientException {
      throw const DeanFlowException(
        DeanFlowErrorKind.network,
        'Серверге қосылу мүмкін болмады. API мекенжайы мен желіні тексеріңіз.',
      );
    }
    if (response.statusCode == 401 && token != null && token == _token) {
      _clearSession();
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw _statusError(response.statusCode);
    }
    return response;
  }

  Uri _endpoint(String path, Map<String, String>? query) {
    const localHosts = {'localhost', '127.0.0.1', '::1', '10.0.2.2'};
    final secure = _baseUrl.scheme == 'https';
    final local =
        _baseUrl.scheme == 'http' && localHosts.contains(_baseUrl.host);
    if ((!secure && !local) ||
        _baseUrl.host.isEmpty ||
        _baseUrl.userInfo.isNotEmpty ||
        _baseUrl.hasQuery ||
        _baseUrl.hasFragment) {
      throw const DeanFlowException(
        DeanFlowErrorKind.configuration,
        'API үшін HTTPS немесе жергілікті сынақ мекенжайын көрсетіңіз.',
      );
    }
    final basePath = _baseUrl.path.replaceFirst(RegExp(r'/+$'), '');
    return _baseUrl.replace(path: '$basePath$path', queryParameters: query);
  }

  String _requireToken() =>
      _token ??
      (throw const DeanFlowException(
        DeanFlowErrorKind.unauthorized,
        'Жүйеге қайта кіріңіз.',
      ));

  void _clearSession() {
    _token = null;
    _user = null;
    _lookups = null;
  }
}

Object? _body(http.Response response) =>
    jsonDecode(utf8.decode(response.bodyBytes));

Map<String, dynamic> _object(http.Response response) =>
    _body(response) as Map<String, dynamic>;

T _parse<T>(T Function() decode) {
  try {
    return decode();
  } on FormatException {
    throw _invalidResponse;
  } on TypeError {
    throw _invalidResponse;
  }
}

const _invalidResponse = DeanFlowException(
  DeanFlowErrorKind.server,
  'Сервер жауабының пішімі жарамсыз.',
);

DeanFlowException _statusError(int status) => switch (status) {
  400 || 422 => const DeanFlowException(
    DeanFlowErrorKind.validation,
    'Міндетті өрістер мен енгізілген деректерді тексеріңіз.',
  ),
  401 => const DeanFlowException(
    DeanFlowErrorKind.unauthorized,
    'Кіру деректерін тексеріңіз немесе жүйеге қайта кіріңіз.',
  ),
  403 => const DeanFlowException(
    DeanFlowErrorKind.forbidden,
    'Бұл әрекетке құқығыңыз жеткіліксіз.',
  ),
  404 => const DeanFlowException(
    DeanFlowErrorKind.notFound,
    'Жазба табылмады.',
  ),
  409 => const DeanFlowException(
    DeanFlowErrorKind.conflict,
    'Деректер қайшылығы анықталды. Тізімді жаңартып көріңіз.',
  ),
  _ => const DeanFlowException(
    DeanFlowErrorKind.server,
    'Сервер сұранысты орындай алмады.',
  ),
};
