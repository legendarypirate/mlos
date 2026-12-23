class PersonalNoteItem {
  const PersonalNoteItem({
    required this.id,
    required this.title,
    this.body,
    this.deadlineAt,
    this.notifiedAt,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String? body;
  final String? deadlineAt;
  final String? notifiedAt;
  final String? createdAt;
  final String? updatedAt;

  bool get hasDeadline => deadlineAt != null && deadlineAt!.isNotEmpty;

  DateTime? get deadlineDate {
    if (!hasDeadline) return null;
    return DateTime.tryParse(deadlineAt!);
  }

  bool get isPastDeadline {
    final d = deadlineDate;
    if (d == null) return false;
    return !d.isAfter(DateTime.now());
  }

  factory PersonalNoteItem.fromJson(Map<String, dynamic> json) {
    return PersonalNoteItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString(),
      deadlineAt: json['deadline_at']?.toString(),
      notifiedAt: json['notified_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }
}

class PersonalNoteCreatePayload {
  const PersonalNoteCreatePayload({
    required this.title,
    this.body,
    this.deadlineAt,
  });

  final String title;
  final String? body;
  final DateTime? deadlineAt;

  Map<String, dynamic> toJson() => {
        'title': title,
        if (body != null && body!.trim().isNotEmpty) 'body': body!.trim(),
        if (deadlineAt != null) 'deadline_at': deadlineAt!.toUtc().toIso8601String(),
      };
}

class PersonalNoteSubmitResult {
  const PersonalNoteSubmitResult({required this.ok, required this.message});

  final bool ok;
  final String message;
}
