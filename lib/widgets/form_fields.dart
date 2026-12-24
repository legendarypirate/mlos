import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

/// Label above a field: 14px, weight 600.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.onest(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.text,
      ),
    );
  }
}

/// Error text under a field.
class FieldError extends StatelessWidget {
  const FieldError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: GoogleFonts.onest(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppTheme.danger,
        ),
      ),
    );
  }
}

OutlineInputBorder _border(Color color, [double width = 1.5]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );

/// Input look of the redesign: 52 high, radius 14, 1.5px controlBorder.
InputDecoration appInputDecoration({
  String? hint,
  bool error = false,
  Widget? prefixIcon,
  Widget? suffixIcon,
  EdgeInsetsGeometry? contentPadding,
}) {
  final normal = error ? AppTheme.danger : AppTheme.controlBorder;
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.onest(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: AppTheme.muted,
    ),
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: AppTheme.card,
    isDense: true,
    contentPadding:
        contentPadding ??
        const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    border: _border(normal),
    enabledBorder: _border(normal),
    disabledBorder: _border(AppTheme.line),
    focusedBorder: _border(error ? AppTheme.danger : AppTheme.accent, 2),
    errorBorder: _border(AppTheme.danger),
    focusedErrorBorder: _border(AppTheme.danger, 2),
  );
}

TextStyle get appInputTextStyle => GoogleFonts.onest(
  fontSize: 16,
  height: 22 / 16,
  fontWeight: FontWeight.w600,
  color: AppTheme.text,
);

/// Text field with its label above and the error under it.
class LabeledTextField extends StatelessWidget {
  const LabeledTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.caps = false,
    this.maxLines = 1,
    this.minLines,
    this.errorText,
    this.onChanged,
    this.enabled = true,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final bool caps;
  final int? maxLines;
  final int? minLines;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final error = errorText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FieldLabel(label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          minLines: minLines,
          enabled: enabled,
          onChanged: onChanged,
          inputFormatters: inputFormatters,
          textCapitalization:
              caps ? TextCapitalization.characters : TextCapitalization.none,
          style: appInputTextStyle,
          decoration: appInputDecoration(hint: hint, error: error != null),
        ),
        if (error != null) FieldError(error),
      ],
    );
  }
}

/// A field that opens a picker (sheet, list): value and an optional second
/// line, an icon on the right. Shows [hint] in muted text when empty.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    this.label,
    required this.value,
    required this.hint,
    required this.onTap,
    this.subtitle,
    this.icon = Icons.expand_more_rounded,
    this.errorText,
  });

  final String? label;
  final String? value;
  final String hint;
  final String? subtitle;
  final VoidCallback? onTap;
  final IconData icon;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final v = value;
    final empty = v == null || v.isEmpty;
    final error = errorText;
    final sub = subtitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[FieldLabel(label!), const SizedBox(height: 6)],
        Material(
          color: AppTheme.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: error != null ? AppTheme.danger : AppTheme.controlBorder,
              width: 1.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            empty ? hint : v,
                            style: GoogleFonts.onest(
                              fontSize: 16,
                              height: 22 / 16,
                              fontWeight:
                                  empty ? FontWeight.w500 : FontWeight.w600,
                              color: empty ? AppTheme.muted : AppTheme.text,
                            ),
                          ),
                          if (!empty && sub != null && sub.isNotEmpty)
                            Text(
                              sub,
                              style: GoogleFonts.onest(
                                fontSize: 14,
                                height: 19 / 14,
                                color: AppTheme.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(icon, color: AppTheme.muted, size: 22),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (error != null) FieldError(error),
      ],
    );
  }
}
