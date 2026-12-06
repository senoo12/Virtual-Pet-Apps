import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/session.dart';
import '../theme.dart';

/// Menyediakan [Session] ke seluruh pohon widget.
class SessionScope extends InheritedNotifier<Session> {
  const SessionScope({super.key, required Session session, required super.child}) : super(notifier: session);

  static Session of(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(s != null, 'SessionScope tidak ditemukan');
    return s!.notifier!;
  }

  /// Ambil tanpa ikut mendengarkan perubahan.
  static Session read(BuildContext context) {
    final s = context.getInheritedWidgetOfExactType<SessionScope>();
    assert(s != null, 'SessionScope tidak ditemukan');
    return s!.notifier!;
  }
}

String errorText(Object e) {
  if (e is ApiException) return e.message;
  return 'Ada yang tidak beres. Coba lagi ya.';
}

void showMsg(BuildContext context, String text) {
  final m = ScaffoldMessenger.maybeOf(context);
  m?.hideCurrentSnackBar();
  m?.showSnackBar(SnackBar(content: Text(text)));
}

void showError(BuildContext context, Object e) => showMsg(context, errorText(e));

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.color = C.primary,
    this.height = 54,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Color color;
  final double height;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: const Color(0xFF8A82A6),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: inter(16, w: FontWeight.w600),
        ),
        child: loading
            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (icon != null) ...[icon!, const SizedBox(width: 8)],
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ]),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 44,
        child: TextButton(
          onPressed: onPressed,
          child: Text(label, style: inter(14, w: FontWeight.w500, color: C.muted)),
        ),
      );
}

class StepBar extends StatelessWidget {
  const StepBar({super.key, required this.step});
  final int step; // 1..3
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        child: Row(children: [
          for (var i = 1; i <= 3; i++) ...[
            Expanded(
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: i <= step ? C.primary : C.lavDeep,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            if (i < 3) const SizedBox(width: 6),
          ],
        ]),
      );
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = Colors.white, this.radius = 24});
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final double radius;
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius)),
        child: child,
      );
}

class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, required this.letter, required this.color, this.size = 28});
  final String letter;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: C.bg, width: 2),
        ),
        child: Text(letter, style: inter(size * 0.43, w: FontWeight.w600, color: Colors.white)),
      );
}

/// Halaman dengan isi yang bisa digulir dan tombol di bawah.
class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(message, textAlign: TextAlign.center, style: inter(14, color: C.sub)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ]),
        ),
      );
}

class BackCircle extends StatelessWidget {
  const BackCircle({super.key, this.onTap});
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Kembali',
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap ?? () => Navigator.of(context).maybePop(),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.arrow_back_rounded, color: C.ink, size: 22),
          ),
        ),
      );
}
