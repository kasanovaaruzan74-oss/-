const directionOptions = ['Кіріс', 'Шығыс', 'Ішкі'];
const priorityOptions = ['Төмен', 'Қалыпты', 'Жоғары', 'Шұғыл'];

enum DeanFlowErrorKind {
  unauthorized,
  forbidden,
  validation,
  notFound,
  conflict,
  network,
  server,
  configuration,
}

class DeanFlowException implements Exception {
  const DeanFlowException(this.kind, this.message);

  final DeanFlowErrorKind kind;
  final String message;

  @override
  String toString() => message;
}

class UserSession {
  const UserSession({
    required this.id,
    required this.fullName,
    required this.email,
    required this.roleName,
  });

  factory UserSession.fromJson(Map<String, dynamic> json) => UserSession(
    id: json['user_id'] as int,
    fullName: json['full_name'] as String,
    email: json['email'] as String,
    roleName: json['role'] as String,
  );

  final int id;
  final String fullName;
  final String email;
  final String roleName;

  bool get isAdmin => roleName == 'Administrator';

  String get roleLabel => switch (roleName) {
    'Administrator' => 'Әкімші',
    'DeanerySpecialist' => 'Деканат маманы',
    'Executor' => 'Орындаушы',
    'Student' => 'Студент',
    _ => roleName,
  };
}

class LookupItem {
  const LookupItem({required this.id, required this.name, this.code});

  factory LookupItem.fromJson(Map<String, dynamic> json) => LookupItem(
    id: json['id'] as int,
    name: json['name'] as String,
    code: json['code'] as String?,
  );

  final int id;
  final String name;
  final String? code;
}

class DocumentLookups {
  const DocumentLookups({
    required this.types,
    required this.statuses,
    required this.departments,
  });

  factory DocumentLookups.fromJson(Map<String, dynamic> json) {
    List<LookupItem> lookupList(String key) => List.unmodifiable(
      (json[key] as List<dynamic>).map(
        (item) => LookupItem.fromJson(item as Map<String, dynamic>),
      ),
    );

    return DocumentLookups(
      types: lookupList('types'),
      statuses: lookupList('statuses'),
      departments: lookupList('departments'),
    );
  }

  final List<LookupItem> types;
  final List<LookupItem> statuses;
  final List<LookupItem> departments;

  LookupItem? type(int id) => _find(types, id);
  LookupItem? status(int id) => _find(statuses, id);
  LookupItem? department(int? id) => _find(departments, id);

  LookupItem? _find(List<LookupItem> items, int? id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }
}

class DocumentDraft {
  const DocumentDraft({
    required this.title,
    required this.documentTypeId,
    required this.statusId,
    this.departmentId,
    this.direction = 'Ішкі',
    this.priority = 'Қалыпты',
    this.description,
    this.deadline,
  });

  final String title;
  final int documentTypeId;
  final int statusId;
  final int? departmentId;
  final String direction;
  final String priority;
  final String? description;
  final DateTime? deadline;

  Map<String, Object?> toJson() => {
    'title': title.trim(),
    'document_type_id': documentTypeId,
    'status_id': statusId,
    'department_id': departmentId,
    'direction': direction,
    'priority': priority,
    'description': _cleanDescription(description),
    'due_date': deadline == null ? null : _apiDate(deadline!),
  };
}

class DeanDocument {
  const DeanDocument({
    required this.id,
    required this.registrationNumber,
    required this.title,
    required this.documentType,
    required this.status,
    required this.priority,
    required this.createdAt,
    required this.documentTypeId,
    required this.statusId,
    required this.direction,
    this.description,
    this.deadline,
    this.departmentId,
    this.department,
    this.statusCode,
    this.isArchived = false,
    this.createdByUserId,
    this.completedAt,
  });

  factory DeanDocument.fromJson(
    Map<String, dynamic> json,
    DocumentLookups lookups,
  ) {
    final typeId = json['document_type_id'] as int;
    final statusId = json['status_id'] as int;
    final departmentId = json['department_id'] as int?;
    final status = lookups.status(statusId);

    return DeanDocument(
      id: json['document_id'] as int,
      registrationNumber: json['registration_number'] as String,
      title: json['title'] as String,
      documentType: lookups.type(typeId)?.name ?? '№$typeId',
      status: status?.name ?? '№$statusId',
      priority: json['priority'] as String,
      createdAt: _apiTimestamp(json['registered_at'] as String),
      documentTypeId: typeId,
      statusId: statusId,
      direction: json['direction'] as String,
      description: json['description'] as String?,
      deadline: _optionalDate(json['due_date'] as String?),
      departmentId: departmentId,
      department: lookups.department(departmentId)?.name,
      statusCode: status?.code,
      isArchived: json['is_archived'] as bool? ?? false,
      createdByUserId: json['created_by_user_id'] as int?,
      completedAt: _optionalTimestamp(json['completed_at'] as String?),
    );
  }

  final int id;
  final String registrationNumber;
  final String title;
  final String documentType;
  final String status;
  final String priority;
  final DateTime createdAt;
  final int documentTypeId;
  final int statusId;
  final String direction;
  final String? description;
  final DateTime? deadline;
  final int? departmentId;
  final String? department;
  final String? statusCode;
  final bool isArchived;
  final int? createdByUserId;
  final DateTime? completedAt;

  Map<String, Object?> toJson() => {
    ...DocumentDraft(
      title: title,
      documentTypeId: documentTypeId,
      statusId: statusId,
      departmentId: departmentId,
      direction: direction,
      priority: priority,
      description: description,
      deadline: deadline,
    ).toJson(),
    'document_id': id,
    'registration_number': registrationNumber,
    'registered_at': createdAt.toUtc().toIso8601String(),
    'is_archived': isArchived,
    'created_by_user_id': createdByUserId,
    'completed_at': completedAt?.toUtc().toIso8601String(),
  };
}

String? _cleanDescription(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

String _apiDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year.toString().padLeft(4, '0')}-$month-$day';
}

DateTime? _optionalDate(String? source) =>
    source == null ? null : DateTime.parse(source);

DateTime? _optionalTimestamp(String? source) =>
    source == null ? null : _apiTimestamp(source);

DateTime _apiTimestamp(String source) {
  final timestamp = DateTime.parse(source);
  // Lab 8 stores UTC registration timestamps. SQLite omits the offset.
  return timestamp.isUtc ? timestamp : DateTime.parse('${source}Z');
}
