import 'dart:convert';

import 'package:deanflow_mobile/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'uses the protected Lab 8 API for login, lookups and document CRUD',
    () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        final route = '${request.method} ${request.url.path}';
        calls.add(route);
        if (route == 'GET /') {
          return jsonResponse({'auth_required': true});
        }
        if (route == 'POST /auth/login') {
          expect(jsonDecode(request.body), {
            'email': 'admin@example.invalid',
            'password': 'test-passphrase',
          });
          return jsonResponse({
            'access_token': 'mock-session',
            'token_type': 'bearer',
          });
        }

        expect(request.headers['authorization'], 'Bearer mock-session');
        switch (route) {
          case 'GET /auth/me':
            return jsonResponse(profile);
          case 'GET /documents/lookups':
            return jsonResponse({
              'types': [
                {'id': 1, 'name': 'Студент өтініші', 'code': 'application'},
              ],
              'statuses': [
                {'id': 1, 'name': 'Тіркелді', 'code': 'registered'},
              ],
              'departments': [],
            });
          case 'GET /documents':
            return jsonResponse([documentResponse()]);
          case 'GET /documents/7':
            return jsonResponse(documentResponse());
          case 'POST /documents':
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['title'], 'Студенттің өтініші');
            expect(body['document_type_id'], 1);
            expect(body['status_id'], 1);
            expect(body.containsKey('registration_number'), isFalse);
            return jsonResponse(documentResponse(), status: 201);
          case 'PATCH /documents/7':
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['title'], 'Жаңартылған өтініш');
            return jsonResponse(
              documentResponse(title: body['title'] as String),
            );
          case 'DELETE /documents/7':
          case 'POST /auth/logout':
            return http.Response('', 204);
          default:
            fail('Unexpected request $route');
        }
      });
      addTearDown(client.close);
      final repository = ApiDeanFlowRepository(baseUrl: apiUrl, client: client);

      await repository.signIn('admin@example.invalid', 'test-passphrase');
      expect(await repository.restoreSession(), isNotNull);
      await repository.getLookups();
      expect((await repository.listDocuments()).single.id, 7);
      expect((await repository.getDocument(7)).title, 'Студенттің өтініші');
      final created = await repository.createDocument(
        draft('Студенттің өтініші'),
      );
      expect(created.id, 7);
      final updated = await repository.updateDocument(
        created.id,
        draft('Жаңартылған өтініш'),
      );
      expect(updated.title, 'Жаңартылған өтініш');
      await repository.deleteDocument(updated.id);
      await repository.signOut();
      expect(await repository.restoreSession(), isNull);

      expect(
        calls,
        containsAllInOrder([
          'GET /',
          'POST /auth/login',
          'GET /auth/me',
          'GET /documents/lookups',
          'GET /documents',
          'GET /documents/7',
          'POST /documents',
          'PATCH /documents/7',
          'DELETE /documents/7',
          'POST /auth/logout',
        ]),
      );
    },
  );

  test(
    'does not transmit a password to a Lab 8 server with protection disabled',
    () async {
      final calls = <String>[];
      final client = MockClient((request) async {
        calls.add('${request.method} ${request.url.path}');
        return jsonResponse({'auth_required': false});
      });
      addTearDown(client.close);
      final repository = ApiDeanFlowRepository(baseUrl: apiUrl, client: client);

      await expectLater(
        repository.signIn('admin@example.invalid', 'test-passphrase'),
        throwsA(repositoryError('configuration')),
      );
      expect(calls, ['GET /']);
    },
  );

  test(
    'normalizes invalid credentials, rejected deletion and lost network',
    () async {
      var rejectCredentials = true;
      var disconnect = false;
      final client = MockClient((request) async {
        if (disconnect) {
          throw http.ClientException('fixture network failure');
        }
        switch ('${request.method} ${request.url.path}') {
          case 'GET /':
            return jsonResponse({'auth_required': true});
          case 'POST /auth/login':
            return rejectCredentials
                ? jsonResponse({
                    'detail': 'Қате тіркелгі деректері',
                  }, status: 401)
                : jsonResponse({
                    'access_token': 'mock-session',
                    'token_type': 'bearer',
                  });
          case 'GET /auth/me':
            return jsonResponse(profile);
          case 'DELETE /documents/7':
            return jsonResponse({'detail': 'Құқық жеткіліксіз'}, status: 403);
          default:
            fail('Unexpected request ${request.method} ${request.url.path}');
        }
      });
      addTearDown(client.close);
      final repository = ApiDeanFlowRepository(baseUrl: apiUrl, client: client);

      await expectLater(
        repository.signIn('admin@example.invalid', 'wrong-password'),
        throwsA(repositoryError('unauthorized')),
      );
      expect(await repository.restoreSession(), isNull);
      rejectCredentials = false;
      await repository.signIn('admin@example.invalid', 'test-passphrase');
      await expectLater(
        repository.deleteDocument(7),
        throwsA(repositoryError('forbidden')),
      );
      disconnect = true;
      await expectLater(
        repository.listDocuments(),
        throwsA(repositoryError('network')),
      );
    },
  );

  test(
    'clears an expired session and keeps server diagnostics private',
    () async {
      final client = MockClient((request) async {
        switch ('${request.method} ${request.url.path}') {
          case 'GET /':
            return jsonResponse({'auth_required': true});
          case 'POST /auth/login':
            return jsonResponse({'access_token': 'mock-session'});
          case 'GET /auth/me':
            return jsonResponse(profile);
          case 'GET /documents/lookups':
            return jsonResponse({
              'detail': 'fixture private trace',
            }, status: 401);
          default:
            fail('Unexpected request ${request.method} ${request.url.path}');
        }
      });
      addTearDown(client.close);
      final repository = ApiDeanFlowRepository(baseUrl: apiUrl, client: client);
      await repository.signIn('admin@example.invalid', 'test-passphrase');

      await expectLater(
        repository.listDocuments(),
        throwsA(
          allOf(
            repositoryError('unauthorized'),
            isA<DeanFlowException>().having(
              (error) => error.message,
              'message',
              isNot(contains('fixture private trace')),
            ),
          ),
        ),
      );
      expect(await repository.restoreSession(), isNull);
    },
  );
}

final apiUrl = Uri.parse('https://deanflow.example.invalid/');

const profile = {
  'user_id': 1,
  'email': 'admin@example.invalid',
  'full_name': 'Демо әкімші',
  'role': 'Administrator',
};

DocumentDraft draft(String title) =>
    DocumentDraft(title: title, documentTypeId: 1, statusId: 1);

Map<String, Object?> documentResponse({String title = 'Студенттің өтініші'}) =>
    {
      'document_id': 7,
      'registration_number': 'DF-2026-00000007',
      'document_type_id': 1,
      'status_id': 1,
      'department_id': null,
      'created_by_user_id': 1,
      'title': title,
      'description': null,
      'direction': 'Ішкі',
      'priority': 'Қалыпты',
      'registered_at': '2026-11-16T10:00:00Z',
      'due_date': null,
      'completed_at': null,
      'is_archived': false,
    };

http.Response jsonResponse(Object? value, {int status = 200}) => http.Response(
  jsonEncode(value),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Matcher repositoryError(String kind) =>
    isA<DeanFlowException>().having((error) => error.kind.name, 'kind', kind);
