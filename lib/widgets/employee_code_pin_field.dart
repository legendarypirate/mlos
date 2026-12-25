import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';

/// PIN-style boxes for entering an employee code (one character per cell).
class EmployeeCodePinField extends StatefulWidget {
  const EmployeeCodePinField({
    super.key,
    this.length = 6,
    this.boxSize = 42,
    this.gap = 8,
    this.controller,
    this.focusNode,
    this.onChanged,
    this.onCompleted,
    this.autofocus = false,
  });

  final int length;
  final double boxSize;
  final double gap;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;
  final bool autofocus;

  double get totalWidth => length * boxSize + (length - 1) * gap;

  @override
  State<EmployeeCodePinField> createState() => _EmployeeCodePinFieldState();
}

class _EmployeeCodePinFieldState extends State<EmployeeCodePinField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;
  bool _ownsCtrl = false;
  bool _ownsFocus = false;
  bool _completedEmitted = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _ctrl = widget.controller!;
    } else {
      _ctrl = TextEditingController();
      _ownsCtrl = true;
    }
    if (widget.focusNode != null) {
      _focus = widget.focusNode!;
    } else {
      _focus = FocusNode();
      _ownsFocus = true;
    }
    _ctrl.addListener(_onTextChanged);
    _focus.addListener(_onFocusChanged);
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onTextChanged() {
    final v = _ctrl.text;
    widget.onChanged?.call(v);
    if (v.length < widget.length) {
      _completedEmitted = false;
    } else if (!_completedEmitted) {
      _completedEmitted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onCompleted?.call(v);
      });
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onTextChanged);
    _focus.removeListener(_onFocusChanged);
    if (_ownsCtrl) _ctrl.dispose();
    if (_ownsFocus) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final code = _ctrl.text.toUpperCase();
    final cursorAt = code.length.clamp(0, widget.length);
    final boxH = widget.boxSize * 1.15;

    return SizedBox(
      width: widget.totalWidth,
      height: boxH,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: List.generate(widget.length, (i) {
              final filled = i < code.length;
              final char = filled ? code[i] : '';
              final active = _focus.hasFocus && i == cursorAt;
              return Padding(
                padding: EdgeInsets.only(right: i < widget.length - 1 ? widget.gap : 0),
                child: _PinCell(
                  size: widget.boxSize,
                  char: char,
                  active: active,
                  filled: filled,
                ),
              );
            }),
          ),
          Positioned.fill(
            child: Theme(
              data: Theme.of(context).copyWith(
                inputDecorationTheme: const InputDecorationTheme(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                ),
              ),
              child: TextField(
                controller: _ctrl,
                focusNode: _focus,
                maxLength: widget.length,
                keyboardType: TextInputType.text,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [],
                showCursor: false,
                enableInteractiveSelection: false,
                style: const TextStyle(color: Colors.transparent, fontSize: 1, height: 1),
                strutStyle: const StrutStyle(fontSize: 1, height: 1),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  counterText: '',
                  isCollapsed: true,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                  LengthLimitingTextInputFormatter(widget.length),
                  _UpperCaseTextFormatter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PinCell extends StatelessWidget {
  const _PinCell({
    required this.size,
    required this.char,
    required this.active,
    required this.filled,
  });

  final double size;
  final String char;
  final bool active;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final borderColor = active
        ? AppTheme.accent
        : filled
            ? AppTheme.accent.withValues(alpha: 0.6)
            : AppTheme.controlBorder;

    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: size,
        height: size * 1.15,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: active ? 2 : 1.5),
        ),
        child: active && char.isEmpty
            ? Container(width: 2, height: 22, color: AppTheme.accent)
            : Text(
                char,
                style: GoogleFonts.onest(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }
}

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}
