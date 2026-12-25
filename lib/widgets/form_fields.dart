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
    AppTheme.watch(context);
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
    AppTheme.watch(context);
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
    errorStyle: GoogleFonts.onest(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppTheme.danger,
    ),
    errorMaxLines: 3,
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
    AppTheme.watch(context);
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
    AppTheme.watch(context);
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

/// Label above any field widget, with the spacing of the redesign.
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [FieldLabel(label), const SizedBox(height: 6), child],
    );
  }
}

/// Dropdown in the input look. A [value] that is not among [items] shows
/// the hint instead of failing.
class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
    this.validator,
  });

  final T? value;
  final String hint;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    T? safe;
    if (value != null) {
      for (final item in items) {
        if (item.value == value) {
          safe = value;
          break;
        }
      }
    }
    return DropdownButtonFormField<T>(
      // ignore: deprecated_member_use
      value: safe,
      isExpanded: true,
      validator: validator,
      style: appInputTextStyle,
      dropdownColor: AppTheme.card,
      borderRadius: BorderRadius.circular(14),
      icon: Icon(Icons.expand_more_rounded, color: AppTheme.muted),
      hint: Text(
        hint,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.onest(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: AppTheme.muted,
        ),
      ),
      decoration: appInputDecoration(),
      items: items,
      onChanged: onChanged,
    );
  }
}

/// The biggest input on a fuel form: liters.
class BigNumberField extends StatelessWidget {
  const BigNumberField({
    super.key,
    required this.controller,
    this.hint = '0',
    this.unit = 'л',
    this.validator,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hint;
  final String unit;
  final FormFieldValidator<String>? validator;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final big = GoogleFonts.onest(
      fontSize: 30,
      height: 36 / 30,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      color: AppTheme.text,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return TextFormField(
      controller: controller,
      enabled: enabled,
      validator: validator,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: big,
      decoration: appInputDecoration(
        hint: hint,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        suffixIcon: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Align(
            widthFactor: 1,
            alignment: Alignment.centerRight,
            child: Text(
              unit,
              style: GoogleFonts.onest(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
          ),
        ),
      ).copyWith(
        hintStyle: GoogleFonts.onest(
          fontSize: 20,
          height: 36 / 20,
          fontWeight: FontWeight.w600,
          color: AppTheme.muted,
        ),
      ),
    );
  }
}
