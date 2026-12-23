/// Typed peer-review payloads (mobile API snake_case).

class PeerEmployee {
  const PeerEmployee({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.username,
    this.position,
    this.photo,
    this.code,
    this.departmentId,
    this.departmentName,
    this.reviewedToday = false,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String? username;
  final String? position;
  final String? photo;
  final String? code;
  final String? departmentId;
  final String? departmentName;
  final bool reviewedToday;

  String get displayName {
    final u = username?.trim();
    if (u != null && u.isNotEmpty) return u;
    final full = '$lastName $firstName'.trim();
    return full.isEmpty ? '—' : full;
  }

  PeerEmployee copyWith({bool? reviewedToday}) {
    return PeerEmployee(
      id: id,
      firstName: firstName,
      lastName: lastName,
      username: username,
      position: position,
      photo: photo,
      code: code,
      departmentId: departmentId,
      departmentName: departmentName,
      reviewedToday: reviewedToday ?? this.reviewedToday,
    );
  }

  factory PeerEmployee.fromJson(Map<String, dynamic> json) {
    return PeerEmployee(
      id: json['id']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      username: json['username']?.toString(),
      position: json['position']?.toString(),
      photo: json['photo']?.toString(),
      code: json['code']?.toString(),
      departmentId: json['department_id']?.toString(),
      departmentName: json['department_name']?.toString(),
      reviewedToday: json['reviewed_today'] == true,
    );
  }
}

class PeerReviewPerson {
  const PeerReviewPerson({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.username,
    this.position,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String? username;
  final String? position;

  String get displayName {
    final u = username?.trim();
    if (u != null && u.isNotEmpty) return u;
    final full = '$lastName $firstName'.trim();
    return full.isEmpty ? '—' : full;
  }

  factory PeerReviewPerson.fromJson(dynamic raw) {
    if (raw is! Map) {
      return const PeerReviewPerson(id: '', firstName: '', lastName: '');
    }
    final json = Map<String, dynamic>.from(raw);
    return PeerReviewPerson(
      id: json['id']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      username: json['username']?.toString(),
      position: json['position']?.toString(),
    );
  }
}

class PeerReviewItem {
  const PeerReviewItem({
    required this.id,
    required this.score,
    required this.comment,
    required this.reviewDate,
    this.reply,
    this.canReply = false,
    this.reviewer,
    this.reviewee,
  });

  final String id;
  final int score;
  final String comment;
  final String reviewDate;
  final String? reply;
  final bool canReply;
  final PeerReviewPerson? reviewer;
  final PeerReviewPerson? reviewee;

  factory PeerReviewItem.fromJson(Map<String, dynamic> json) {
    final scoreRaw = json['score'];
    final score = scoreRaw is int
        ? scoreRaw
        : int.tryParse(scoreRaw?.toString() ?? '') ?? 0;
    return PeerReviewItem(
      id: json['id']?.toString() ?? '',
      score: score,
      comment: json['comment']?.toString() ?? '',
      reviewDate: json['review_date']?.toString() ?? '',
      reply: json['reply']?.toString(),
      canReply: json['can_reply'] == true,
      reviewer: PeerReviewPerson.fromJson(json['reviewer']),
      reviewee: PeerReviewPerson.fromJson(json['reviewee']),
    );
  }
}

class PeerReviewMine {
  const PeerReviewMine({required this.given, required this.received});

  final List<PeerReviewItem> given;
  final List<PeerReviewItem> received;
}

enum PeerReviewSubmitStatus { success, conflict, failure }

class PeerReviewSubmitResult {
  const PeerReviewSubmitResult({
    required this.status,
    this.message,
  });

  final PeerReviewSubmitStatus status;
  final String? message;

  bool get ok =>
      status == PeerReviewSubmitStatus.success ||
      status == PeerReviewSubmitStatus.conflict;
}
