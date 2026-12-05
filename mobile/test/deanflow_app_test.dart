import 'package:deanflow_mobile/data/repository.dart';
import 'package:deanflow_mobile/deanflow_app.dart';
import 'package:deanflow_mobile/presentation/document_rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('login masks the password and reports invalid form input', (
    tester,
  ) async {
    await openApp(tester);
    final password = find.descendant(
      of: target('login-password'),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(password).obscureText, isTrue);

    await enter(tester, 'login-email', 'not-an-email');
    await tap(tester, 'login-submit');

    expect(find.text(validateEmail('not-an-email')!), findsOneWidget);
    expect(find.text(validatePassword('')!), findsOneWidget);
    expect(target('nav-documents'), findsNothing);
  });

  testWidgets(
    'executor can open a document and edit controls, but cannot delete',
    (tester) async {
      final repository = await openApp(tester);
      await enter(tester, 'login-email', demoExecutorEmail);
      await enter(tester, 'login-password', demoPassword);
      await tap(tester, 'login-submit');
      final initialDocument = (await repository.listDocuments()).first;
      expect(target('nav-home'), findsOneWidget);

      await tap(tester, 'nav-documents');
      await tap(tester, 'document-${initialDocument.id}');
      expect(find.text(initialDocument.title), findsWidgets);
      expect(target('edit-document'), findsOneWidget);
      expect(target('delete-document'), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tap(tester, 'nav-profile');
      expect(find.text(demoExecutorEmail), findsOneWidget);
      await tap(tester, 'sign-out');
      expect(target('login-email'), findsOneWidget);
      expect(await repository.restoreSession(), isNull);
    },
  );

  testWidgets('sign-out hides documents even if remote revocation fails', (
    tester,
  ) async {
    final repository = await openApp(tester, OfflineRevocationRepository());
    await enter(tester, 'login-email', demoExecutorEmail);
    await enter(tester, 'login-password', demoPassword);
    await tap(tester, 'login-submit');
    await tap(tester, 'nav-profile');
    await tap(tester, 'sign-out');

    expect(await repository.restoreSession(), isNull);
    expect(target('login-email'), findsOneWidget);
    expect(target('nav-documents'), findsNothing);
  });

  testWidgets('disconnected register shows an error and recovers on retry', (
    tester,
  ) async {
    final repository = UnavailableDocumentsRepository();
    await openApp(tester, repository);
    await enter(tester, 'login-email', demoExecutorEmail);
    await enter(tester, 'login-password', demoPassword);
    await tap(tester, 'login-submit');
    await tap(tester, 'nav-documents');

    expect(find.text('Байланыс үзілді'), findsOneWidget);
    expect(target('document-1'), findsNothing);
    repository.available = true;
    final retry = find.text('Қайта жүктеу');
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(find.text('Байланыс үзілді'), findsNothing);
    expect(target('document-1'), findsOneWidget);
  });

  testWidgets('the register can change the visual order from date to title', (
    tester,
  ) async {
    await openApp(tester);
    await enter(tester, 'login-email', demoExecutorEmail);
    await enter(tester, 'login-password', demoPassword);
    await tap(tester, 'login-submit');
    await tap(tester, 'nav-documents');
    final latest = target('document-1');
    final firstByTitle = target('document-3');
    expect(
      tester.getTopLeft(latest).dy,
      lessThan(tester.getTopLeft(firstByTitle).dy),
    );

    await tap(tester, 'document-sort');
    await tester.tap(find.text(DocumentSort.title.label));
    await tester.pumpAndSettle();

    expect(
      tester.getTopLeft(firstByTitle).dy,
      lessThan(tester.getTopLeft(latest).dy),
    );
  });

  testWidgets(
    'administrator can add, search, edit and confirm document removal',
    (tester) async {
      final repository = await openApp(tester);
      await enter(tester, 'login-email', demoAdminEmail);
      await enter(tester, 'login-password', demoPassword);
      await tap(tester, 'login-submit');
      await tap(tester, 'nav-documents');
      final originalCount = (await repository.listDocuments()).length;
      await tap(tester, 'add-document');
      await tap(tester, 'editor-save');
      expect(find.text(validateTitle('')!), findsOneWidget);
      expect((await repository.listDocuments()).length, originalCount);

      final longTitle = 'ә' * 251;
      await enter(tester, 'editor-title', longTitle);
      await tap(tester, 'editor-save');
      expect(find.text(validateTitle(longTitle)!), findsOneWidget);
      expect((await repository.listDocuments()).length, originalCount);

      const newTitle = 'Жаңа академиялық өтініш';
      await enter(tester, 'editor-title', newTitle);
      await enter(
        tester,
        'editor-description',
        'Деканатқа жолданған тест жазбасы.',
      );
      await tap(tester, 'editor-save');
      final created = (await repository.listDocuments()).singleWhere(
        (document) => document.title == newTitle,
      );
      final documentKey = 'document-${created.id}';

      await enter(tester, 'document-search', 'бұл жазба тіркелмеген');
      expect(target(documentKey), findsNothing);
      expect(find.text('Сәйкес құжат табылмады'), findsOneWidget);
      await enter(tester, 'document-search', 'АКАДЕМИЯЛЫҚ');
      expect(target(documentKey), findsOneWidget);
      await tap(tester, documentKey);
      await tap(tester, 'edit-document');

      const changedTitle = 'Өңделген академиялық өтініш';
      await enter(tester, 'editor-title', changedTitle);
      await tap(tester, 'editor-save');
      expect((await repository.getDocument(created.id)).title, changedTitle);
      await tap(tester, 'delete-document');

      expect(target('confirm-delete'), findsOneWidget);
      expect((await repository.getDocument(created.id)).title, changedTitle);
      await tap(tester, 'cancel-delete');
      expect(target('confirm-delete'), findsNothing);
      expect((await repository.getDocument(created.id)).title, changedTitle);

      await tap(tester, 'delete-document');
      await tap(tester, 'confirm-delete');
      expect(target(documentKey), findsNothing);
      expect(
        (await repository.listDocuments()).any(
          (document) => document.id == created.id,
        ),
        isFalse,
      );
    },
  );
}

Future<DemoDeanFlowRepository> openApp(
  WidgetTester tester, [
  DemoDeanFlowRepository? repository,
]) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  repository ??= DemoDeanFlowRepository();
  await tester.pumpWidget(DeanFlowApp(repository: repository));
  await tester.pumpAndSettle();
  return repository;
}

class OfflineRevocationRepository extends DemoDeanFlowRepository {
  @override
  Future<void> signOut() async {
    await super.signOut();
    throw const DeanFlowException(
      DeanFlowErrorKind.network,
      'Серверге қосылу мүмкін болмады.',
    );
  }
}

class UnavailableDocumentsRepository extends DemoDeanFlowRepository {
  bool available = false;

  @override
  Future<List<DeanDocument>> listDocuments() async {
    if (!available) {
      throw const DeanFlowException(
        DeanFlowErrorKind.network,
        'Серверге қосылу мүмкін болмады.',
      );
    }
    return super.listDocuments();
  }
}

Finder target(String key) => find.byKey(ValueKey(key));

Future<void> tap(WidgetTester tester, String key) async {
  final finder = target(key);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String key, String value) async {
  final finder = target(key);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, value);
  await tester.pumpAndSettle();
}
