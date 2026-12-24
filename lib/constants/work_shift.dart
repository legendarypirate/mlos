/// The work shift shown on Нүүр (shift row and road progress).
///
/// TODO(api): these are hardcoded for everyone. Load the employee's real
/// shift (start, end, name, location) from the API when it provides them.
class WorkShift {
  WorkShift._();

  static const int startHour = 9;
  static const int startMinute = 0;
  static const int endHour = 18;
  static const int endMinute = 0;

  static const String startLabel = '09:00';
  static const String endLabel = '18:00';
  static const String description = 'Өглөөний ээлж, Төв оффис';

  static DateTime startOn(DateTime day) =>
      DateTime(day.year, day.month, day.day, startHour, startMinute);

  static DateTime endOn(DateTime day) =>
      DateTime(day.year, day.month, day.day, endHour, endMinute);
}
