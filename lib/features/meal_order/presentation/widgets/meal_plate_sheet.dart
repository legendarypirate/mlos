import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

/// 35 Mongolian Cyrillic letters — last 3 of Улсын дугаар, laid out 5×7.
const mongolianCyrillicLetters = [
  'А', 'Б', 'В', 'Г', 'Д', 'Е', 'Ё',
  'Ж', 'З', 'И', 'Й', 'К', 'Л', 'М',
  'Н', 'О', 'Ө', 'П', 'Р', 'С', 'Т',
  'У', 'Ү', 'Ф', 'Х', 'Ц', 'Ч', 'Ш',
  'Щ', 'Ъ', 'Ы', 'Ь', 'Э', 'Ю', 'Я',
];

const _letterSet = {
  ...mongolianCyrillicLetters,
};

/// Latin lookalikes used on some stored plates → Cyrillic for the 5×7 pad.
const _latinToCyr = {
  'A': 'А',
  'B': 'В',
  'E': 'Е',
  'K': 'К',
  'M': 'М',
  'H': 'Н',
  'O': 'О',
  'P': 'Р',
  'C': 'С',
  'T': 'Т',
  'Y': 'У',
  'X': 'Х',
};

/// Driver meal-order plate entry: digits + last 3 letters from a 5×7 Cyrillic pad.
Future<String?> showMealPlateSheet(
  BuildContext context, {
  String? initialPlate,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => MealPlateSheet(initialPlate: initialPlate),
  );
}

class MealPlateSheet extends StatefulWidget {
  const MealPlateSheet({super.key, this.initialPlate});

  final String? initialPlate;

  @override
  State<MealPlateSheet> createState() => _MealPlateSheetState();
}

class _MealPlateSheetState extends State<MealPlateSheet> {
  String _digits = '';
  String _letters = '';

  static const _maxDigits = 6;
  static const _letterCount = 3;

  @override
  void initState() {
    super.initState();
    _parse(widget.initialPlate);
  }

  void _parse(String? raw) {
    final plate = (raw ?? '').replaceAll(RegExp(r'[\s\-–—_]'), '').toUpperCase();
    if (plate.length < _letterCount) return;
    final folded = plate.split('').map((ch) => _latinToCyr[ch] ?? ch).join();
    final tail = folded.substring(folded.length - _letterCount);
    final head = folded.substring(0, folded.length - _letterCount);
    if (!tail.split('').every(_letterSet.contains)) return;
    var digits = head.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > _maxDigits) {
      digits = digits.substring(digits.length - _maxDigits);
    }
    _digits = digits;
    _letters = tail;
  }

  String get _plate => '$_digits$_letters';

  bool get _canSubmit =>
      _digits.length >= 2 && _letters.length == _letterCount;

  void _tapDigit(String d) {
    HapticFeedback.selectionClick();
    if (_letters.isNotEmpty) return;
    if (_digits.length >= _maxDigits) return;
    setState(() => _digits += d);
  }

  void _tapLetter(String ch) {
    HapticFeedback.selectionClick();
    if (_digits.isEmpty) return;
    if (_letters.length >= _letterCount) return;
    setState(() => _letters += ch);
  }

  void _backspace() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_letters.isNotEmpty) {
        _letters = _letters.substring(0, _letters.length - 1);
      } else if (_digits.isNotEmpty) {
        _digits = _digits.substring(0, _digits.length - 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderColor,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Улсын дугаар',
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Сууж буй техникийн дугаарыг оруулна уу',
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  color: AppTheme.mutedText,
                ),
              ),
              const SizedBox(height: 14),
              _platePreview(),
              const SizedBox(height: 14),
              _numberPad(),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Сүүлийн 3 үсэг',
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: AppTheme.mutedText,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              _letterPad(),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: AppTheme.primaryButtonStyle,
                  onPressed: _canSubmit
                      ? () => Navigator.of(context).pop(_plate)
                      : null,
                  child: Text(
                    'БАТЛАХ',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: AppTheme.onNeon,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _platePreview() {
    final visibleDigits = _digits.length < 4 ? 4 : _digits.length;
    final digitSlots = List.generate(visibleDigits, (i) {
      final filled = i < _digits.length;
      return _Slot(
        text: filled ? _digits[i] : '',
        active: _letters.isEmpty && i == _digits.length,
        dim: !filled,
      );
    });

    final letterSlots = List.generate(_letterCount, (i) {
      final filled = i < _letters.length;
      return _Slot(
        text: filled ? _letters[i] : '',
        active: _digits.isNotEmpty && !filled && i == _letters.length,
        dim: !filled,
        letter: true,
      );
    });

    return Row(
      children: [
        for (var i = 0; i < digitSlots.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(child: _slotBox(digitSlots[i])),
        ],
        const SizedBox(width: 8),
        for (var i = 0; i < letterSlots.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(child: _slotBox(letterSlots[i])),
        ],
      ],
    );
  }

  Widget _slotBox(_Slot slot) {
    return Container(
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: slot.letter
            ? AppTheme.neon.withValues(alpha: 0.10)
            : AppTheme.screenBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: slot.active ? AppTheme.neon : AppTheme.borderColor,
          width: slot.active ? 1.6 : 1,
        ),
      ),
      child: Text(
        slot.text,
        style: GoogleFonts.nunito(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: slot.dim ? AppTheme.mutedText.withValues(alpha: 0.35) : AppTheme.darkText,
        ),
      ),
    );
  }

  Widget _numberPad() {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '⌫'],
    ];
    return Column(
      children: rows.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: row.map((key) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: key.isEmpty
                      ? const SizedBox(height: 42)
                      : _key(
                          key,
                          onTap: key == '⌫' ? _backspace : () => _tapDigit(key),
                        ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  Widget _letterPad() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: mongolianCyrillicLetters.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        childAspectRatio: 1.15,
      ),
      itemBuilder: (context, i) {
        final ch = mongolianCyrillicLetters[i];
        return _key(ch, compact: true, onTap: () => _tapLetter(ch));
      },
    );
  }

  Widget _key(String label, {required VoidCallback onTap, bool compact = false}) {
    return Material(
      color: AppTheme.screenBg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: compact ? null : 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: compact ? 14 : 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkText,
            ),
          ),
        ),
      ),
    );
  }
}

class _Slot {
  const _Slot({
    required this.text,
    this.active = false,
    this.dim = false,
    this.letter = false,
  });

  final String text;
  final bool active;
  final bool dim;
  final bool letter;
}
