import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';
import '../constants/mongolian_register_alphabet.dart';

class MongolianRegisterField extends StatefulWidget {
  const MongolianRegisterField({
    super.key,
    required this.enabled,
    required this.value,
    required this.onChanged,
  });

  final bool enabled;
  final MongolianRegisterNumber value;
  final ValueChanged<MongolianRegisterNumber> onChanged;

  @override
  State<MongolianRegisterField> createState() => _MongolianRegisterFieldState();
}

class _MongolianRegisterFieldState extends State<MongolianRegisterField> {
  late final TextEditingController _digitsController;
  int? _activeLetterSlot;

  @override
  void initState() {
    super.initState();
    _digitsController = TextEditingController(text: widget.value.digits);
  }

  @override
  void didUpdateWidget(covariant MongolianRegisterField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value.digits != widget.value.digits &&
        _digitsController.text != widget.value.digits) {
      _digitsController.text = widget.value.digits;
    }
  }

  @override
  void dispose() {
    _digitsController.dispose();
    super.dispose();
  }

  void _emit(MongolianRegisterNumber next) {
    widget.onChanged(next);
    setState(() {});
  }

  void _pickLetter(int slot) {
    if (!widget.enabled) return;
    setState(() => _activeLetterSlot = slot);
  }

  void _selectLetter(String letter) {
    final slot = _activeLetterSlot;
    if (slot == null) return;

    final next = MongolianRegisterNumber(
      letter1: slot == 0 ? letter : widget.value.letter1,
      letter2: slot == 1 ? letter : widget.value.letter2,
      digits: widget.value.digits,
    );
    _emit(next);
    setState(() => _activeLetterSlot = slot == 0 ? 1 : null);
  }

  Widget _letterBox(String label, String? letter, int slot) {
    final active = _activeLetterSlot == slot;
    return SizedBox(
      width: 34,
      child: InkWell(
        onTap: widget.enabled ? () => _pickLetter(slot) : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? AppTheme.neon : AppTheme.borderColor,
              width: active ? 1.6 : 1,
            ),
          ),
          child: Text(
            letter ?? label,
            style: GoogleFonts.nunito(
              fontSize: letter == null ? 10 : 15,
              fontWeight: FontWeight.w800,
              color: letter == null ? AppTheme.mutedText : AppTheme.darkText,
            ),
          ),
        ),
      ),
    );
  }

  Widget _letterGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _activeLetterSlot == 0
              ? '1-р үсэг сонгоно уу'
              : '2-р үсэг сонгоно уу',
          style: GoogleFonts.nunito(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppTheme.mutedText,
          ),
        ),
        const SizedBox(height: 6),
        ...mongolianRegisterAlphabetRows.map(
          (row) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children:
                  row
                      .map(
                        (letter) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: InkWell(
                              onTap: () => _selectLetter(letter),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppTheme.screenBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppTheme.borderColor),
                                ),
                                child: Text(
                                  letter,
                                  style: GoogleFonts.nunito(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.darkText,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final display = widget.value.toDisplay();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Регистр', style: AppTheme.labelStyle),
        const SizedBox(height: 8),
        if (!widget.enabled)
          Text(
            widget.value.toValue() ?? '—',
            style: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.darkText,
              letterSpacing: 1.2,
            ),
          )
        else ...[
          Row(
            children: [
              _letterBox('1', widget.value.letter1, 0),
              const SizedBox(width: 6),
              _letterBox('2', widget.value.letter2, 1),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _digitsController,
                  keyboardType: TextInputType.number,
                  maxLength: mongolianRegisterDigitLength,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AppTheme.darkText,
                  ),
                  decoration: AppTheme.inputDecoration(
                    hint: '12345678',
                  ).copyWith(counterText: ''),
                  onChanged: (raw) {
                    _emit(
                      MongolianRegisterNumber(
                        letter1: widget.value.letter1,
                        letter2: widget.value.letter2,
                        digits: raw,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            display,
            style: GoogleFonts.nunito(
              fontSize: 12,
              color: AppTheme.mutedText,
              letterSpacing: 1.1,
            ),
          ),
          if (_activeLetterSlot != null) ...[
            const SizedBox(height: 12),
            _letterGrid(),
          ],
        ],
      ],
    );
  }
}
