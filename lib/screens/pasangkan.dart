import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Langkah 1: sambungkan dengan pasangan (kode sendiri atau masukkan kode).
class PasangkanScreen extends StatefulWidget {
  const PasangkanScreen({super.key});
  @override
  State<PasangkanScreen> createState() => _PasangkanScreenState();
}

class _PasangkanScreenState extends State<PasangkanScreen> {
  bool _mine = true;
  bool _busy = false;
  bool _copied = false;
  Couple? _couple;
  Timer? _poll;
  final _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Kalau sudah pernah bikin kode, tampilkan lagi (server idempoten).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = SessionScope.read(context);
      if (s.me?.couple != null) {
        _couple = s.me!.couple;
        _startPoll();
      } else {
        _makeCode();
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _makeCode() async {
    final s = SessionScope.read(context);
    setState(() => _busy = true);
    try {
      final c = await s.api.createCouple();
      if (!mounted) return;
      setState(() => _couple = c);
      await s.refreshMe();
      _startPoll();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// WebSocket memberi tahu lewat `couple.joined`; polling jadi cadangan.
  void _startPoll() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => SessionScope.read(context).refreshMe());
  }

  Future<void> _join() async {
    final s = SessionScope.read(context);
    final code = _code.text.trim().toUpperCase();
    if (!RegExp(r'^[A-HJ-KM-NP-Z2-9]{6}$').hasMatch(code)) {
      showMsg(context, 'Kodenya 6 karakter, huruf dan angka.');
      return;
    }
    setState(() => _busy = true);
    try {
      await s.api.joinCouple(code);
      await s.refreshMe();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final code = (_couple ?? s.me?.couple)?.inviteCode ?? '';
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const StepBar(step: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Langkah 1 dari 3', style: inter(13, color: C.muted)),
                const SizedBox(height: 2),
                Text('Sambungkan dengan pasangan', style: fredoka(28, w: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  'Satu peliharaan dirawat berdua. Yang bikin kode memilih hewan dan namanya, yang masuk pakai kode langsung kenalan.',
                  style: inter(14, color: C.sub, height: 1.5),
                ),
                const SizedBox(height: 20),
                _tabs(),
                const SizedBox(height: 16),
                _mine ? _kodeku(code) : _punyaKode(),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: C.mintBg, borderRadius: BorderRadius.circular(18)),
                  child: Row(children: [
                    const Icon(Icons.lock_outline_rounded, color: Color(0xFF1F7A6F), size: 22),
                    const SizedBox(width: 12),
                    Expanded(child: Text('Satu akun hanya bisa tersambung ke satu pasangan.', style: inter(13, color: const Color(0xFF1F4D46), height: 1.4))),
                  ]),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(children: [
              if (!_mine) PrimaryButton(label: 'Sambungkan & kenalan', loading: _busy, onPressed: _join),
              GhostButton(label: 'Keluar', onPressed: () => s.signOut()),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _tabs() {
    Widget tab(String label, bool on, VoidCallback f) => Expanded(
          child: GestureDetector(
            onTap: f,
            child: Container(
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: on ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(12)),
              child: Text(label, style: inter(14, w: FontWeight.w600, color: on ? C.ink : C.sub)),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: C.lav, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        tab('Kodeku', _mine, () => setState(() => _mine = true)),
        tab('Punya kode', !_mine, () => setState(() => _mine = false)),
      ]),
    );
  }

  Widget _kodeku(String code) {
    final chars = code.padRight(6, ' ').substring(0, 6).split('');
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Text('Kode undanganmu', style: inter(13, color: C.muted)),
        const SizedBox(height: 14),
        _busy && code.isEmpty
            ? const SizedBox(height: 52, child: Center(child: CircularProgressIndicator(color: C.primary)))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (final ch in chars)
                  Container(
                    width: 40,
                    height: 52,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(12)),
                    child: Text(ch.trim(), style: fredoka(26, w: FontWeight.w700)),
                  ),
              ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: code.isEmpty
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (mounted) setState(() => _copied = true);
                      },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: C.lav, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(_copied ? 'Tersalin' : 'Salin kode', style: inter(14, w: FontWeight.w600)),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const _PulseDot(),
          const SizedBox(width: 8),
          Flexible(child: Text('Menunggu pasanganmu memasukkan kode…', style: inter(13, color: C.sub))),
        ]),
        const SizedBox(height: 4),
        Text('Kode berlaku 24 jam.', style: inter(12, color: C.muted)),
      ]),
    );
  }

  Widget _punyaKode() => Panel(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Kode dari pasangan', style: inter(13, w: FontWeight.w600)),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            maxLength: 6,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]'))],
            style: fredoka(24).copyWith(letterSpacing: 6),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Contoh: 7K2QM9',
              hintStyle: fredoka(18, w: FontWeight.w500, color: C.muted).copyWith(letterSpacing: 1),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.lav, width: 1.5)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.primary, width: 1.5)),
            ),
          ),
          const SizedBox(height: 8),
          Text('6 karakter, huruf dan angka. Kode berlaku 24 jam.', style: inter(12, color: C.muted)),
        ]),
      );
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween<double>(begin: 0.35, end: 1).animate(_c),
        child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: C.gold, shape: BoxShape.circle)),
      );
}
