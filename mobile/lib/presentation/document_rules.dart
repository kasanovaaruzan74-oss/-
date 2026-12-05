import '../data/models.dart';

enum DocumentSort {
  newest('Жаңалары бірінші'),
  oldest('Ескілері бірінші'),
  title('Атауы бойынша');

  const DocumentSort(this.label);
  final String label;
}

String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Электрондық поштаны енгізіңіз.';
  if (email.length > 254 ||
      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Электрондық пошта форматын тексеріңіз.';
  }
  return null;
}

String? validatePassword(String? value) {
  if (value == null || value.isEmpty) return 'Құпиясөзді енгізіңіз.';
  if (value.runes.length > 128) return 'Құпиясөз 128 таңбадан аспауы керек.';
  return null;
}

String? validateTitle(String? value) {
  final length = (value ?? '').trim().runes.length;
  if (length < 3) return 'Атау кемінде 3 таңбадан тұруы керек.';
  if (length > 250) return 'Атау 250 таңбадан аспауы керек.';
  return null;
}

String? validateDescription(String? value) {
  if ((value ?? '').trim().runes.length > 3000) {
    return 'Сипаттама 3000 таңбадан аспауы керек.';
  }
  return null;
}

List<DeanDocument> findDocuments(
  List<DeanDocument> documents, {
  String query = '',
  DocumentSort sort = DocumentSort.newest,
  String? direction,
}) {
  final normalizedQuery = query.trim().toLowerCase();
  final filtered = documents.where((document) {
    final matchesDirection =
        direction == null || document.direction == direction;
    return matchesDirection &&
        (document.title.toLowerCase().contains(normalizedQuery) ||
            document.registrationNumber.toLowerCase().contains(
              normalizedQuery,
            ));
  }).toList();
  filtered.sort((left, right) {
    final primary = switch (sort) {
      DocumentSort.newest => right.createdAt.compareTo(left.createdAt),
      DocumentSort.oldest => left.createdAt.compareTo(right.createdAt),
      DocumentSort.title => left.title.toLowerCase().compareTo(
        right.title.toLowerCase(),
      ),
    };
    return primary == 0 ? left.id.compareTo(right.id) : primary;
  });
  return filtered;
}

String documentDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day.$month.${date.year}';
}
