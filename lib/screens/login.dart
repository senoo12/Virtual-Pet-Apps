import 'package:flutter/material.dart';

import '../art/art.dart';
import '../core/api.dart';
import '../theme.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _bob =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat(reverse: true);
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _busy = false;
  bool _show = false;
  Map<String, String> _err = {};

  @override
  void dispose() {
    _bob.dispose();
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final s = SessionScope.read(context);
    final email = _email.text.trim();
    final pass = _password.text;
    final err = <String, String>{};
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) err['email'] = 'Email tidak valid';
    if (pass.length < 8 || pass.length > 72) err['password'] = 'Password 8-72 karakter';
    if (err.isNotEmpty) {
      setState(() => _err = err);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _err = {};
      _busy = true;
    });
    try {
      await s.signIn(email, pass, displayName: _name.text.trim());
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _err = e.fields);
        showError(context, e);
      }
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _bobbing(Widget child, double phase) => AnimatedBuilder(
        animation: _bob,
        builder: (_, c) {
          final t = Curves.easeInOut.transform((_bob.value + phase) % 1.0);
          return Transform.translate(offset: Offset(0, -8 * t), child: c);
        },
        child: child,
      );

  InputDecoration _dec(String label, String? err, {Widget? suffix}) => InputDecoration(
        labelText: label,
        errorText: err,
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.lav, width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.primary, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.dangerBar, width: 1.5)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: C.dangerBar, width: 1.5)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SingleChildScrollView(
        child: Column(children: [
          Container(
            height: 380,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: C.lav,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(children: [
                const SizedBox(height: 40),
                Text('Mochi', style: fredoka(40, w: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('Rawat peliharaan bareng, walau beda kota', style: inter(14, color: C.sub)),
                const Spacer(),
                Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  _bobbing(const PetView(species: 'kucing', size: 130), 0),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 70),
                    child: Icon(Icons.favorite_rounded, color: C.rose, size: 28),
                  ),
                  _bobbing(const PetView(species: 'kelinci', size: 130), 0.5),
                ]),
                const SizedBox(height: 22),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
            child: AutofillGroup(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Masuk untuk mulai', textAlign: TextAlign.center, style: fredoka(22)),
                const SizedBox(height: 16),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: _dec('Email', _err['email']),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: !_show,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.next,
                  decoration: _dec(
                    'Password',
                    _err['password'],
                    suffix: IconButton(
                      tooltip: _show ? 'Sembunyikan password' : 'Tampilkan password',
                      icon: Icon(_show ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: C.muted),
                      onPressed: () => setState(() => _show = !_show),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _name,
                  maxLength: 40,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _busy ? null : _submit(),
                  decoration: _dec('Nama panggilan (opsional)', _err['display_name']).copyWith(counterText: ''),
                ),
                const SizedBox(height: 4),
                Text('Dipakai kalau akunmu baru dibuat. Pasanganmu melihat nama ini.', style: inter(12, color: C.muted)),
                const SizedBox(height: 16),
                PrimaryButton(label: 'Masuk', loading: _busy, onPressed: _submit, height: 56),
                const SizedBox(height: 12),
                Text(
                  'Belum punya akun? Gak perlu daftar, akunmu dibuat otomatis saat pertama masuk. Password 8-72 karakter.',
                  textAlign: TextAlign.center,
                  style: inter(13, color: C.muted, height: 1.5),
                ),
                const SizedBox(height: 20),
                Text(
                  'Dengan masuk, kamu setuju dengan Ketentuan dan Kebijakan Privasi.',
                  textAlign: TextAlign.center,
                  style: inter(12, color: C.muted, height: 1.5),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
