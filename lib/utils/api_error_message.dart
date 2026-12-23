/// User-facing API / network error text — hide URLs, Prisma traces, etc.
class ApiException implements Exception {
  ApiException(this.message, {this.code, this.status});

  final String message;
  final String? code;
  final int? status;

  @override
  String toString() => message;
}

const _defaultServerError = 'Серверийн алдаа гарлаа';
const _defaultNetworkError = 'Серверт холбогдож чадсангүй';

const _apiCodeMap = <String, String>{
  'FUEL_ISSUE_PENDING_HAUL_UNLOAD':
      'Энэ техник дээр дахин түлш олгохын өмнө төслийн тээвэр дээр ачилт, буулгалтыг (рейс) дуусгана уу',
};

const _apiMessageMap = <String, String>{
  'Insufficient fuel stock in tank': 'Савны үлдэгдэл хүрэлцэхгүй байна',
  'Insufficient fuel stock in source vehicle tank':
      'Өгөх техникийн үлдэгдэл хүрэлцэхгүй байна',
  'Insufficient fuel stock in destination vehicle tank':
      'Хүлээн авах техникийн үлдэгдэл хүрэлцэхгүй байна',
  'Issue number already exists': 'Олголтын дугаар давхардаж байна',
  'Could not allocate issue number':
      'Олголтын дугаар үүсгэж чадсангүй. Дахин оролдоно уу',
  'Transfer number already exists': 'Шилжүүлэлтийн дугаар давхардаж байна',
  'Could not allocate transfer number': 'Шилжүүлэлтийн дугаар үүсгэж чадсангүй',
  'Intake number already exists': 'Авалтын дугаар давхардаж байна',
  'Could not allocate intake number': 'Авалтын дугаар үүсгэж чадсангүй',
  'Fuel issue not found': 'Олголт олдсонгүй',
  'Employee is not assigned to a driver position':
      'Сонгосон ажилтан жолоочийн албан тушаалтай биш байна',
  'Driver (employee) not found': 'Жолооч олдсонгүй',
  'Энэ техник дээр дахин түлш олгохын өмнө төслийн тээвэр дээр ачилт, буулгалтыг (рейс) дуусгана уу':
      'Энэ техник дээр дахин түлш олгохын өмнө төслийн тээвэр дээр ачилт, буулгалтыг (рейс) дуусгана уу',
  'Current password is incorrect': 'Одоогийн нууц үг буруу байна',
  'New password must be different from current password':
      'Шинэ нууц үг хуучин нууц үгнээс өөр байх ёстой',
  'Анхны нэвтрэлтээр нууц үгээ солино уу':
      'Эхлээд нууц үгээ солино уу',
};

bool isTechnicalErrorMessage(String raw) {
  final lower = raw.toLowerCase();
  if (lower.isEmpty) return true;

  const needles = [
    'clientexception',
    'socketexception',
    'handshakeexception',
    'timeouterror',
    'failed host lookup',
    'connection refused',
    'connection reset',
    'network is unreachable',
    'invalid `prisma',
    'prisma.',
    'invocation:',
    'api.mlos',
    'mlos.mn',
    'rcos.mn',
    'http://',
    'https://',
    'format exception',
    'unexpected character',
    'os error',
    'errno',
    'stack trace',
    'dart:',
  ];

  for (final n in needles) {
    if (lower.contains(n)) return true;
  }
  return false;
}

String sanitizeApiMessage(
  String? raw, {
  String? fallback,
  int? statusCode,
}) {
  final fb = fallback ?? _defaultServerError;
  if (raw == null || raw.trim().isEmpty) {
    if (statusCode != null && statusCode >= 500) return _defaultServerError;
    return fb;
  }

  final trimmed = raw.trim();
  if (isTechnicalErrorMessage(trimmed)) {
    if (statusCode != null && statusCode >= 500) return _defaultServerError;
    return _defaultNetworkError;
  }

  return _apiMessageMap[trimmed] ?? trimmed;
}

String extractErrorMessage(Object error) {
  if (error is ApiException) return error.message;
  var text = error.toString().trim();
  const prefix = 'Exception: ';
  if (text.startsWith(prefix)) {
    text = text.substring(prefix.length).trim();
  }
  return text;
}

/// Resolve any caught error to a short Mongolian message for SnackBar / UI.
String resolveApiError(
  Object? error, {
  String? action,
  String? fallback,
}) {
  final fb = fallback ?? _defaultServerError;
  if (error == null) return action != null ? '$action: $fb' : fb;

  if (error is ApiException && error.code != null) {
    final byCode = _apiCodeMap[error.code!];
    if (byCode != null) {
      return action != null ? '$action: $byCode' : byCode;
    }
  }

  final raw = extractErrorMessage(error);
  final reason = sanitizeApiMessage(raw, fallback: fb);
  return action != null ? '$action: $reason' : reason;
}

/// Wrap low-level HTTP failures before they reach UI code.
Never rethrowAsApiException(Object error, {String? fallback}) {
  throw ApiException(resolveApiError(error, fallback: fallback));
}
