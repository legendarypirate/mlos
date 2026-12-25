import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

/// The one filled main button of a page: 56 high, radius 16, accent.
///
/// [loading] shows a spinner and blocks taps. [muted] only changes the look
/// (grey, e.g. "not ready yet"): the button stays tappable.
class MainButton extends StatelessWidget {
  const MainButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.muted = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final bg = muted ? AppTheme.blockedBg : AppTheme.accentFill;
    final fg = muted ? AppTheme.blockedFg : AppTheme.onAccent;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: loading ? bg : AppTheme.blockedBg,
          disabledForegroundColor: loading ? fg : AppTheme.blockedFg,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child:
            loading
                ? SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
                )
                : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 24),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: GoogleFonts.onest(
                            fontSize: 17,
                            height: 22 / 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
      ),
    );
  }
}

/// Outlined accent button (second action next to the main one).
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 56,
    this.neutral = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  /// Text-coloured instead of accent, for "all good" actions (red never
  /// means good).
  final bool neutral;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return SizedBox(
      width: double.infinity,
      height: height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: neutral ? AppTheme.ok : AppTheme.accent,
          backgroundColor: AppTheme.card,
          side: BorderSide(
            color: neutral ? AppTheme.ok : AppTheme.accent,
            width: 1.5,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 22), const SizedBox(width: 8)],
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fixed bottom area of a form page: page colour, 1px line on top.
/// Put it in `Scaffold.bottomNavigationBar`.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.screenBg,
        border: Border(top: BorderSide(color: AppTheme.line)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 6),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: child,
        ),
      ),
    );
  }
}

/// A form page body: the fields scroll, the main button stays at the bottom.
/// Uses a [SingleChildScrollView], so every field stays alive (and is
/// validated) even when it is off screen.
class FormPageBody extends StatelessWidget {
  const FormPageBody({
    super.key,
    required this.children,
    required this.button,
    this.formKey,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 24),
    this.spacing = 18,
  });

  final List<Widget> children;
  final Widget button;
  final GlobalKey<FormState>? formKey;
  final EdgeInsets padding;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    Widget column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: spacing,
      children: children,
    );
    if (formKey != null) column = Form(key: formKey, child: column);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: padding,
            child: column,
          ),
        ),
        BottomActionBar(child: button),
      ],
    );
  }
}

/// Load failed: the message and a retry button.
class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 44, color: AppTheme.muted),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.onest(
                fontSize: 16,
                height: 22 / 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 16),
            SecondaryButton(
              label: 'Дахин оролдох',
              icon: Icons.refresh_rounded,
              height: 48,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating snackbar in the app's look. [ok] for success, else neutral dark;
/// [error] for failures.
void showAppSnack(
  BuildContext context,
  String message, {
  bool ok = false,
  bool error = false,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: GoogleFonts.onest(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor:
          ok ? AppTheme.snackSuccess : (error ? AppTheme.dangerSnack : AppTheme.snackBg),
      // Thin light edge keeps the dark snack apart from dark pages.
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
      ),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
  );
}
