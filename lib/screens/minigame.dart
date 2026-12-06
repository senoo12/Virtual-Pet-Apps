import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../art/art.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _svgFish =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 26 16"><path d="M2 8c4-6 12-7 17-2l5-4v12l-5-4C14 15 6 14 2 8z" fill="#F29A2E"/><circle cx="7" cy="7" r="1.3" fill="#231C3D"/></svg>';
const _svgKue =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><circle cx="12" cy="12" r="10" fill="#D9A066"/><circle cx="8" cy="9" r="1.6" fill="#6B3E22"/><circle cx="15" cy="8" r="1.4" fill="#6B3E22"/><circle cx="13" cy="15" r="1.6" fill="#6B3E22"/><circle cx="8" cy="15" r="1.1" fill="#6B3E22"/></svg>';
const _svgStro =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 26"><path d="M12 6C5 6 3 11 4 15c1 5 5 9 8 9s7-4 8-9c1-4-1-9-8-9z" fill="#E8463C"/><path d="M8 4l4 3 4-3-2 4h-4z" fill="#5C9B4A"/><circle cx="9" cy="12" r=".9" fill="#FFE3A3"/><circle cx="14" cy="11" r=".9" fill="#FFE3A3"/><circle cx="12" cy="17" r=".9" fill="#FFE3A3"/></svg>';
const _svgCabai =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path d="M6 6c-1 8 4 14 14 15-3-3-5-8-6-13-1-3-5-4-8-2z" fill="#D9221C"/><path d="M6 6c0-2 1-3 3-4" stroke="#3F7A2E" stroke-width="2.4" fill="none" stroke-linecap="round"/></svg>';

const _svgs = {'fish': _svgFish, 'kue': _svgKue, 'stro': _svgStro, 'cabai': _svgCabai};

class _Drop {
  final int id;
  final int lane;
  final String type;
  final double v;
  double y;
  _Drop(this.id, this.lane, this.type, this.v, this.y);
}

/// Tangkap Camilan. Permainan jalan di klien; hanya skor akhir yang dikirim ke server,
/// yang menghitung skor tim dan hadiah.
class MiniGameScreen extends StatefulWidget {
  const MiniGameScreen({super.key});
  @override
  State<MiniGameScreen> createState() => _MiniGameScreenState();
}

class _MiniGameScreenState extends State<MiniGameScreen> {
  final _rng = math.Random();
  Timer? _timer;
  Timer? _popTimer;

  bool _running = false;
  bool _done = false;
  int _time = 30;
  int _score = 0;
  int _lane = 1;
  int _tick = 0;
  int _nid = 0;
  final List<_Drop> _items = [];
  ({String text, int lane, bool bad})? _pop;

  MinigameToday? _today; // sebelum main
  MinigameToday? _result; // setelah skor terkirim
  bool _submitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadToday());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _popTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadToday() async {
    try {
      final t = await SessionScope.read(context).api.minigameToday();
      if (mounted) setState(() => _today = t);
    } catch (_) {}
  }

  void _start() {
    _timer?.cancel();
    setState(() {
      _running = true;
      _done = false;
      _time = 30;
      _score = 0;
      _tick = 0;
      _nid = 0;
      _items.clear();
      _pop = null;
      _result = null;
      _submitError = null;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 60), (_) => _step());
  }

  void _step() {
    _tick++;
    final next = <_Drop>[];
    for (final it in _items) {
      it.y += it.v;
      if (it.y >= 78 && it.y <= 90 && it.lane == _lane) {
        final bad = it.type == 'cabai';
        _score = math.max(0, _score + (bad ? -2 : 1));
        _pop = (text: bad ? '-2 Pedas!' : '+1', lane: it.lane, bad: bad);
        _popTimer?.cancel();
        _popTimer = Timer(const Duration(milliseconds: 600), () {
          if (mounted) setState(() => _pop = null);
        });
        continue;
      }
      if (it.y < 104) next.add(it);
    }
    final rate = math.max(9, 16 - _tick ~/ 80);
    if (_tick % rate == 0) {
      const types = ['fish', 'kue', 'stro', 'fish', 'kue', 'cabai'];
      _nid++;
      next.add(_Drop(_nid, _rng.nextInt(3), types[_rng.nextInt(types.length)], 1.6 + _rng.nextDouble() * 0.8 + _tick / 500, -8));
    }
    if (_tick % 16 == 0) _time--;
    if (_time <= 0) {
      _timer?.cancel();
      setState(() {
        _running = false;
        _done = true;
        _time = 0;
        _items.clear();
        _pop = null;
      });
      _submit();
      return;
    }
    setState(() {
      _items
        ..clear()
        ..addAll(next);
    });
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final r = await SessionScope.read(context).api.submitScore(_score);
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) setState(() => _submitError = errorText(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  double _centerFrac(int lane) => (lane * 33.333 + 16.666) / 100;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final target = _today?.target ?? _result?.target ?? 40;
    final partner = _result?.skorPasangan ?? _today?.skorPasangan ?? 0;
    final myBest = math.max(_today?.skorSaya ?? 0, _running || _done ? _score : 0);
    final team = _result?.skorTim ?? (partner + myBest);
    final teamFrac = (team / target).clamp(0.0, 1.0);

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(children: [
              const BackCircle(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Mini game bareng', style: inter(13, color: C.muted)),
                  Text('Tangkap Camilan', style: fredoka(24, w: FontWeight.w700)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('Waktu', style: inter(11, color: C.muted)),
                Text('${_time}s', style: fredoka(22, w: FontWeight.w700)),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(children: [
              Row(children: [
                Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: 'Kamu $myBest', style: inter(13, w: FontWeight.w700)), TextSpan(text: ' + ${s.partnerName} $partner', style: inter(13))]))),
                Text('Target tim $target', style: inter(12, color: C.muted)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(value: teamFrac, minHeight: 10, backgroundColor: C.track, color: team >= target ? C.teal : C.violet),
              ),
              const SizedBox(height: 6),
              Align(alignment: Alignment.centerLeft, child: Text('Capai target bareng → buka kotak hadiah berisi aksesori acak', style: inter(12, color: C.muted))),
            ]),
          ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              decoration: BoxDecoration(color: C.lav, borderRadius: BorderRadius.circular(26)),
              clipBehavior: Clip.antiAlias,
              child: LayoutBuilder(builder: (context, box) {
                final w = box.maxWidth;
                final h = box.maxHeight;
                double left(int lane, double size) => w * _centerFrac(lane) - size / 2;
                return Stack(children: [
                  for (final x in [w / 3, w * 2 / 3])
                    Positioned(left: x - 1, top: 0, bottom: 0, child: Container(width: 2, color: const Color(0xFFD3C9F2))),
                  Positioned(left: 0, right: 0, bottom: 0, height: 40, child: Container(color: const Color(0xFFD3C9F2))),
                  for (final it in _items)
                    Positioned(
                      left: left(it.lane, 36),
                      top: h * it.y / 100,
                      child: SvgPicture.string(_svgs[it.type]!, width: 36, height: 36),
                    ),
                  if (_pop != null)
                    Positioned(
                      top: h * 0.62,
                      left: left(_pop!.lane, 80),
                      width: 80,
                      child: Text(_pop!.text, textAlign: TextAlign.center, style: fredoka(22, w: FontWeight.w700, color: _pop!.bad ? C.dangerBar : C.primary)),
                    ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 140),
                    curve: Curves.easeOut,
                    bottom: 10,
                    left: left(_lane, 96),
                    child: PetView(species: s.species, skin: s.pet?.outfit.skin ?? 'asli', size: 96),
                  ),
                  // zona sentuh: ketuk jalur mana saja untuk pindah
                  Positioned.fill(
                    child: Row(children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: 'Pindah ke jalur ${const ['kiri', 'tengah', 'kanan'][i]}',
                            child: GestureDetector(behavior: HitTestBehavior.translucent, onTap: () => setState(() => _lane = i)),
                          ),
                        ),
                    ]),
                  ),
                  if (!_running && !_done) _overlay(s, 'Pasti seru!', '${s.petName} lapar!', 'Ketuk jalur kiri, tengah, atau kanan buat pindah. Tangkap ikan, kue, dan stroberi. Hindari cabai, skormu berkurang 2.', 'Mulai · 30 detik', _start),
                  if (_done) _resultOverlay(s, target),
                ]);
              }),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _card(List<Widget> children) => Positioned.fill(
        child: Container(
          color: C.ink.withValues(alpha: 0.45),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      );

  Widget _overlay(Session s, String kicker, String title, String body, String cta, VoidCallback f) => _card([
        Text(title, style: fredoka(22)),
        const SizedBox(height: 8),
        Text(body, textAlign: TextAlign.center, style: inter(13, color: C.sub, height: 1.45)),
        const SizedBox(height: 16),
        PrimaryButton(label: cta, onPressed: f, height: 50),
      ]);

  Widget _resultOverlay(Session s, int target) {
    final r = _result;
    final total = r?.skorTim ?? 0;
    String text;
    if (_submitting) {
      text = 'Mengirim skor…';
    } else if (_submitError != null) {
      text = _submitError!;
    } else if (r == null) {
      text = '';
    } else if (r.skorTim >= r.target) {
      text = 'Skor tim $total/${r.target}. ${r.hadiah != null ? 'Kotak hadiah terbuka: ${r.hadiah!.nama}!' : 'Kotak hadiah terbuka!'}';
    } else {
      text = 'Skor tim $total/${r.target}. Kurang ${r.target - total} lagi, ajak ${s.partnerName} main juga!';
    }
    return _card([
      Text('Waktu habis', style: inter(12, w: FontWeight.w600, color: C.muted)),
      const SizedBox(height: 2),
      Text('$_score camilan!', style: fredoka(26, w: FontWeight.w700)),
      const SizedBox(height: 8),
      if (_submitting) const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: C.primary)),
      if (text.isNotEmpty) Text(text, textAlign: TextAlign.center, style: inter(13, color: _submitError != null ? C.danger : C.sub, height: 1.45)),
      const SizedBox(height: 16),
      if (_submitError != null) ...[
        PrimaryButton(label: 'Kirim ulang skor', onPressed: _submit, height: 48),
        const SizedBox(height: 8),
      ],
      PrimaryButton(label: 'Main lagi', onPressed: _submitting ? null : _start, height: 48),
      GhostButton(label: 'Kembali ke ${s.petName}', onPressed: () => Navigator.pop(context)),
    ]);
  }
}
