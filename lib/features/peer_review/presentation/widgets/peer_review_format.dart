import 'package:intl/intl.dart';

String peerReviewTodayLabel() {
  final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
  return 'Үнэлгээ өгөх өдөр: $today';
}
