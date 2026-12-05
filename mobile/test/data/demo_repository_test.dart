import 'package:deanflow_mobile/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'keeps created, updated and removed data across demo repository instances',
    () async {
      final first = DemoDeanFlowRepository();
      await first.signIn(demoAdminEmail, demoPassword);
      final initialCount = (await first.listDocuments()).length;
      final created = await first.createDocument(
        demoDraft('Факультет өтініші'),
      );

      final reopened = DemoDeanFlowRepository();
      await reopened.signIn(demoAdminEmail, demoPassword);
      expect((await reopened.listDocuments()).length, initialCount + 1);
      expect(
        (await reopened.getDocument(created.id)).title,
        'Факультет өтініші',
      );
      await reopened.updateDocument(created.id, demoDraft('Өңделген өтініш'));

      final third = DemoDeanFlowRepository();
      await third.signIn(demoAdminEmail, demoPassword);
      expect((await third.getDocument(created.id)).title, 'Өңделген өтініш');
      await third.deleteDocument(created.id);

      final afterDelete = DemoDeanFlowRepository();
      await afterDelete.signIn(demoAdminEmail, demoPassword);
      expect((await afterDelete.listDocuments()).length, initialCount);
      await expectLater(
        afterDelete.getDocument(created.id),
        throwsA(repoError('notFound')),
      );
    },
  );

  test(
    'requires credentials and keeps documents when an executor cannot delete',
    () async {
      final repository = DemoDeanFlowRepository();
      await expectLater(
        repository.listDocuments(),
        throwsA(repoError('unauthorized')),
      );
      await expectLater(
        repository.signIn(demoExecutorEmail, 'incorrect'),
        throwsA(repoError('unauthorized')),
      );
      await repository.signIn(demoExecutorEmail, demoPassword);
      final record = (await repository.listDocuments()).first;
      await expectLater(
        repository.deleteDocument(record.id),
        throwsA(repoError('forbidden')),
      );
      expect((await repository.getDocument(record.id)).title, record.title);
      await repository.signOut();
      expect(await repository.restoreSession(), isNull);
    },
  );

  test(
    'retains both documents when separate demo instances write together',
    () async {
      final first = DemoDeanFlowRepository();
      final second = DemoDeanFlowRepository();
      await first.signIn(demoAdminEmail, demoPassword);
      await second.signIn(demoExecutorEmail, demoPassword);

      final created = await Future.wait([
        first.createDocument(demoDraft('Бірінші өтініш')),
        second.createDocument(demoDraft('Екінші өтініш')),
      ]);

      expect(created.map((document) => document.id).toSet(), hasLength(2));
      expect(
        (await first.listDocuments()).map((document) => document.title),
        containsAll(['Бірінші өтініш', 'Екінші өтініш']),
      );
    },
  );
}

DocumentDraft demoDraft(String title) =>
    DocumentDraft(title: title, documentTypeId: 1, statusId: 1);

Matcher repoError(String kind) =>
    isA<DeanFlowException>().having((error) => error.kind.name, 'kind', kind);
