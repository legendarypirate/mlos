/// Mongolian Cyrillic letters used for registration numbers (7 rows x 5 columns).
const mongolianRegisterAlphabetRows = <List<String>>[
  ['А', 'Б', 'В', 'Г', 'Д'],
  ['Е', 'Ё', 'Ж', 'З', 'И'],
  ['Й', 'К', 'Л', 'М', 'Н'],
  ['О', 'Ө', 'П', 'Р', 'С'],
  ['Т', 'У', 'Ү', 'Ф', 'Х'],
  ['Ц', 'Ч', 'Ш', 'Щ', 'Ъ'],
  ['Ы', 'Ь', 'Э', 'Ю', 'Я'],
];

const mongolianRegisterLetters = <String>[
  'А', 'Б', 'В', 'Г', 'Д',
  'Е', 'Ё', 'Ж', 'З', 'И',
  'Й', 'К', 'Л', 'М', 'Н',
  'О', 'Ө', 'П', 'Р', 'С',
  'Т', 'У', 'Ү', 'Ф', 'Х',
  'Ц', 'Ч', 'Ш', 'Щ', 'Ъ',
  'Ы', 'Ь', 'Э', 'Ю', 'Я',
];

const mongolianRegisterDigitLength = 8;

class MongolianRegisterNumber {
  MongolianRegisterNumber({this.letter1, this.letter2, this.digits = ''});

  String? letter1;
  String? letter2;
  String digits;

  bool get isComplete =>
      letter1 != null &&
      letter2 != null &&
      RegExp(r'^\d{8}$').hasMatch(digits);

  String toDisplay() {
    final letters = '${letter1 ?? '_'}${letter2 ?? '_'}';
    final tail = digits.padRight(mongolianRegisterDigitLength, '_');
    return '$letters$tail';
  }

  String? toValue() => isComplete ? '${letter1!}${letter2!}$digits' : null;

  static MongolianRegisterNumber parse(String? raw) {
    final value = (raw ?? '').trim().toUpperCase();
    if (value.isEmpty) return MongolianRegisterNumber();

    final match = RegExp(
      r'^([А-ЯӨҮЁ])([А-ЯӨҮЁ])(\d{0,8})$',
      unicode: true,
    ).firstMatch(value);

    if (match == null) {
      return MongolianRegisterNumber();
    }

    return MongolianRegisterNumber(
      letter1: match.group(1),
      letter2: match.group(2),
      digits: match.group(3) ?? '',
    );
  }
}
