import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/main_button.dart';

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
    AppTheme.watch(context);
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                  color: AppTheme.controlBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Улсын дугаар',
                style: GoogleFonts.onest(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Сууж буй техникийн дугаарыг оруулна уу',
                textAlign: TextAlign.center,
                style: GoogleFonts.onest(
                  fontSize: 14,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 14),
              _platePreview(),
              const SizedBox(height: 14),
              _numberPad(),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: const FieldLabel('Сүүлийн 3 үсэг'),
              ),
              const SizedBox(height: 6),
              _letterPad(),
              const SizedBox(height: 12),
              MainButton(
                label: 'Батлах',
                onPressed: _canSubmit
                      ? () => Navigator.of(context).pop(_plate)
                      : null,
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
        color: slot.letter ? AppTheme.tint : AppTheme.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: slot.active ? AppTheme.accent : AppTheme.controlBorder,
          width: slot.active ? 2 : 1.5,
        ),
      ),
      child: Text(
        slot.text,
        style: GoogleFonts.onest(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: AppTheme.text,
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
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: row.map((key) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: key.isEmpty
                      ? const SizedBox(height: 48)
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
        // Keys stay at least 44 high on a 360 wide phone.
        childAspectRatio: 0.92,
      ),
      itemBuilder: (context, i) {
        final ch = mongolianCyrillicLetters[i];
        return _key(ch, compact: true, onTap: () => _tapLetter(ch));
      },
    );
  }

  Widget _key(String label, {required VoidCallback onTap, bool compact = false}) {
    return Material(
      color: AppTheme.segmentBg,
      // Line border so keys stay visible in dark (segmentBg = card there).
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppTheme.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: compact ? null : 48,
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.onest(
              fontSize: compact ? 17 : 22,
              fontWeight: FontWeight.w800,
              color: AppTheme.text,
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
