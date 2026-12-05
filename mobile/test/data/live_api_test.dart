import 'dart:convert';
import 'dart:io';

import 'package:deanflow_mobile/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

const _integrationUrl = String.fromEnvironment('DEANFLOW_INTEGRATION_API_URL');

void main() {
  test(
    'Lab 8 API authenticates, persists CRUD, enforces roles and revokes tokens',
    () async {
      final base = Uri.parse(_integrationUrl);
      expect(base.host, anyOf('127.0.0.1', 'localhost', '::1'));
      final password = Platform.environment['DEANFLOW_ADMIN_PASSWORD'];
      expect(password, isNotNull, reason: 'Set the isolated server password.');
      final adminEmail =
          Platform.environment['DEANFLOW_ADMIN_EMAIL'] ??
          'dana@example.invalid';
      final marker = DateTime.now().microsecondsSinceEpoch;
      final executorEmail = 'mobile-test-$marker@example.invalid';
      final client = _ProfileClient(http.Client());
      addTearDown(client.close);
      final register = await client.post(
        base.resolve('/auth/register'),
        headers: {'content-type': 'application/json; charset=utf-8'},
        body: jsonEncode({
          'full_name': 'Мобильді сынақ',
          'email': executorEmail,
          'password': password,
        }),
      );
      expect(register.statusCode, 201);

      final executor = ApiDeanFlowRepository(baseUrl: base, client: client);
      final admin = ApiDeanFlowRepository(baseUrl: base, client: client);
      expect(await executor.restoreSession(), isNull);
      final executorUser = await executor.signIn(executorEmail, password!);
      expect(executorUser.roleName, 'Executor');
      expect((await admin.signIn(adminEmail, password)).isAdmin, isTrue);
      final adminBearer = client.lastProfileAuthorization!;

      final lookups = await executor.getLookups();
      final type = lookups.types.first;
      final registered = lookups.statuses.firstWhere(
        (status) => status.code == 'REGISTERED',
      );
      final working = lookups.statuses.firstWhere(
        (status) => status.code == 'IN_PROGRESS',
      );
      final created = await executor.createDocument(
        DocumentDraft(
          title: 'Мобильді сынақ $marker',
          documentTypeId: type.id,
          statusId: registered.id,
        ),
      );
      var documentDeleted = false;
      addTearDown(() async {
        if (!documentDeleted) await admin.deleteDocument(created.id);
      });
      expect(created.createdByUserId, executorUser.id);
      expect(created.documentType, type.name);
      expect(created.statusCode, 'REGISTERED');
      expect((await executor.getDocument(created.id)).title, created.title);

      final updated = await executor.updateDocument(
        created.id,
        DocumentDraft(
          title: '${created.title} жаңартылды',
          documentTypeId: type.id,
          statusId: working.id,
          deadline: DateTime(2027, 1, 9),
        ),
      );
      expect(updated.statusCode, 'IN_PROGRESS');
      expect(updated.deadline, DateTime(2027, 1, 9));
      final fresh = ApiDeanFlowRepository(baseUrl: base, client: client);
      await fresh.signIn(executorEmail, password);
      final rows = await fresh.listDocuments();
      expect(
        rows.singleWhere((row) => row.id == created.id).title,
        updated.title,
      );

      await expectLater(
        executor.deleteDocument(created.id),
        throwsA(
          isA<DeanFlowException>().having(
            (error) => error.kind,
            'kind',
            DeanFlowErrorKind.forbidden,
          ),
        ),
      );
      await admin.deleteDocument(created.id);
      documentDeleted = true;
      await expectLater(
        executor.getDocument(created.id),
        throwsA(
          isA<DeanFlowException>().having(
            (error) => error.kind,
            'kind',
            DeanFlowErrorKind.notFound,
          ),
        ),
      );

      await admin.signOut();
      expect(await admin.restoreSession(), isNull);
      final revoked = await client.get(
        base.resolve('/auth/me'),
        headers: {'authorization': adminBearer},
      );
      expect(revoked.statusCode, 401);
      await executor.signOut();
      await fresh.signOut();
    },
    skip: _integrationUrl.isEmpty
        ? 'Run against the protected local FastAPI instance to exercise live integration.'
        : false,
  );
}

class _ProfileClient extends http.BaseClient {
  _ProfileClient(this._client);

  final http.Client _client;
  String? lastProfileAuthorization;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request.url.path == '/auth/me') {
      lastProfileAuthorization = request.headers['authorization'];
    }
    return _client.send(request);
  }

  @override
  void close() => _client.close();
}
