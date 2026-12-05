import 'package:deanflow_mobile/data/models.dart';
import 'package:deanflow_mobile/presentation/document_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('input validation', () {
    test(
      'requires a valid email and a password within the supported length',
      () {
        expect(validateEmail('   '), isNotNull);
        expect(validateEmail('deanflow.example.invalid'), isNotNull);
        expect(validateEmail('  dean@demo.invalid  '), isNull);
        expect(validatePassword(''), isNotNull);
        expect(validatePassword('я' * 128), isNull);
        expect(validatePassword('я' * 129), isNotNull);
      },
    );

    test('rejects blank, short and long document titles after trimming', () {
      expect(validateTitle('   '), isNotNull);
      expect(validateTitle('  Өт  '), isNotNull);
      expect(validateTitle('  Өтінім  '), isNull);
      expect(validateTitle('ә' * 250), isNull);
      expect(validateTitle('ә' * 251), isNotNull);
    });

    test('allows an optional description and enforces its maximum', () {
      expect(validateDescription(null), isNull);
      expect(validateDescription('ә' * 3000), isNull);
      expect(validateDescription('ә' * 3001), isNotNull);
    });
  });

  group('document register', () {
    final documents = [
      document(2, 'Аралық бұйрық жобасы', 'Шығыс', '2026-03-10'),
      document(3, 'Қызметтік хат', 'Ішкі', '2026-03-08'),
      document(1, 'Білім алушы өтініші', 'Кіріс', '2026-03-10'),
    ];

    List<int> ids(Iterable<DeanDocument> matches) =>
        matches.map((document) => document.id).toList();

    test(
      'finds Kazakh titles and registration numbers without case sensitivity',
      () {
        expect(ids(findDocuments(documents, query: '  ҚЫЗМЕТТІК  ')), [3]);
        expect(ids(findDocuments(documents, query: 'df-test-1')), [1]);
        expect(findDocuments(documents, query: 'табылмайтын сөз'), isEmpty);
      },
    );

    test('combines query and direction filtering', () {
      final matches = findDocuments(
        documents,
        query: 'DF-TEST',
        direction: 'Шығыс',
      );
      expect(ids(matches), [2]);
    });

    test(
      'sorts by date or title deterministically and preserves the input',
      () {
        expect(ids(findDocuments(documents)), [1, 2, 3]);
        expect(ids(findDocuments(documents, sort: DocumentSort.oldest)), [
          3,
          1,
          2,
        ]);
        expect(ids(findDocuments(documents, sort: DocumentSort.title)), [
          2,
          1,
          3,
        ]);
        expect(ids(documents), [2, 3, 1]);
      },
    );
  });
}

DeanDocument document(int id, String title, String direction, String date) =>
    DeanDocument(
      id: id,
      registrationNumber: 'DF-TEST-$id',
      documentTypeId: 1,
      documentType: 'Студент өтініші',
      statusId: 1,
      status: 'Тіркелді',
      title: title,
      direction: direction,
      priority: 'Қалыпты',
      createdAt: DateTime.parse('${date}T09:00:00Z'),
    );
