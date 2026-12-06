import 'dart:async';

import 'package:flutter/material.dart';

import '../art/art.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/util.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

class AktivitasScreen extends StatefulWidget {
  const AktivitasScreen({super.key, required this.active});
  final bool active;
  @override
  State<AktivitasScreen> createState() => _AktivitasScreenState();
}

class _AktivitasScreenState extends State<AktivitasScreen> {
  Streak? _streak;
  final List<CareLog> _logs = [];
  int? _next;
  bool _loading = true;
  bool _more = false;
  String? _error;
  StreamSubscription<RealtimeEvent>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sub = SessionScope.read(context).events.listen((e) {
        if (e.type == 'pet.updated' && widget.active) _load(silent: true);
      });
      _load();
    });
  }

  @override
  void didUpdateWidget(covariant AktivitasScreen old) {
    super.didUpdateWidget(old);
    if (!old.active && widget.active) _load(silent: true);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final api = SessionScope.read(context).api;
    if (!silent) setState(() => _loading = true);
    try {
      final r = await Future.wait([api.streak(), api.activity(limit: 20)]);
      final page = r[1] as CarePage;
      if (!mounted) return;
      setState(() {
        _streak = r[0] as Streak;
        _logs
          ..clear()
          ..addAll(page.items);
        _next = page.nextBefore;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = errorText(e);
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_next == null || _more) return;
    setState(() => _more = true);
    try {
      final page = await SessionScope.read(context).api.activity(limit: 20, before: _next);
      if (!mounted) return;
      setState(() {
        _logs.addAll(page.items);
        _next = page.nextBefore;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _more = false);
    }
  }

  static const _verbs = {
    'makan': 'memberi makan',
    'main': 'main lempar bola bareng',
    'elus': 'mengelus',
    'tidur': 'menidurkan',
    'mandi': 'memandikan',
    'musik': 'menyanyi untuk',
    'jalan': 'mengajak jalan-jalan',
    'foto': 'foto bareng',
    'camilan': 'memberi camilan',
    'sikat': 'menyikat gigi',
    'obat': 'memberi obat',
  };

  String _logText(CareLog l, Session s) {
    final who = l.user.id == s.myId ? 'Kamu' : s.partnerName;
    final v = _verbs[l.action] ?? l.action;
    return '$who $v ${s.petName}';
  }

  String _logTime(CareLog l) {
    final t = l.createdAt;
    if (t == null) return '';
    final w = toWib(t);
    final n = nowWib();
    final diff = DateTime.utc(n.year, n.month, n.day).difference(DateTime.utc(w.year, w.month, w.day)).inDays;
    if (diff == 0) return clockWib(t);
    if (diff == 1) return 'Kemarin';
    return tglPendek(t);
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: C.primary,
        onRefresh: () => _load(silent: true),
        child: _loading
            ? ListView(children: const [SizedBox(height: 240), Center(child: CircularProgressIndicator(color: C.primary))])
            : _error != null && _streak == null
                ? ListView(children: [SizedBox(height: 200, child: ErrorRetry(message: _error!, onRetry: _load))])
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    children: [
                      Text('Rawat bareng', style: inter(13, color: C.muted)),
                      Text('Aktivitas', style: fredoka(30, w: FontWeight.w700)),
                      const SizedBox(height: 14),
                      _streakCard(s),
                      const SizedBox(height: 18),
                      Text('Hari ini', style: fredoka(18)),
                      const SizedBox(height: 8),
                      _today(s),
                      const SizedBox(height: 18),
                      Text('Riwayat', style: fredoka(18)),
                      const SizedBox(height: 8),
                      if (_logs.isEmpty)
                        Panel(child: Text('Belum ada aksi rawat. Yuk mulai dari beranda!', style: inter(14, color: C.sub)))
                      else
                        Panel(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          child: Column(children: [
                            for (var i = 0; i < _logs.length; i++) ...[
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                child: Row(children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(color: _logs[i].user.id == s.myId ? C.violet : C.teal, shape: BoxShape.circle),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(_logText(_logs[i], s), style: inter(14))),
                                  Text(_logTime(_logs[i]), style: inter(12, color: C.muted)),
                                ]),
                              ),
                              if (i < _logs.length - 1) const Divider(height: 1, color: C.track),
                            ],
                          ]),
                        ),
                      if (_next != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Center(
                            child: TextButton(
                              onPressed: _more ? null : _loadMore,
                              child: Text(_more ? 'Memuat…' : 'Muat lebih banyak'),
                            ),
                          ),
                        ),
                    ],
                  ),
      ),
    );
  }

  Widget _streakCard(Session s) {
    final st = _streak;
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: C.lav, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: PetView(species: s.species, skin: s.pet?.outfit.skin ?? 'asli', size: 52),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Streak berdua', style: inter(13, color: C.muted)),
              Row(children: [
                const Icon(Icons.local_fire_department_rounded, color: C.orange, size: 24),
                const SizedBox(width: 4),
                Text('${st?.current ?? 0} hari', style: fredoka(26, w: FontWeight.w700)),
              ]),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('Rekor', style: inter(12, color: C.muted)),
            Text('${st?.best ?? 0} hari', style: fredoka(16)),
          ]),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          for (final d in st?.week ?? const <StreakDay>[])
            Expanded(
              child: Column(children: [
                Text(_hari[(DateTime.tryParse(d.date)?.weekday ?? 1) - 1], style: inter(11, color: C.muted, w: FontWeight.w500)),
                const SizedBox(height: 6),
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: d.done ? C.primary : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: d.done ? C.primary : C.lav, width: 2),
                  ),
                  child: d.done ? const Icon(Icons.check_rounded, size: 18, color: Colors.white) : null,
                ),
              ]),
            ),
        ]),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: Text('Hari rawat dihitung dari jam 06.00 WIB. Streak jalan kalau kalian berdua merawat.', style: inter(11, color: C.muted, height: 1.4)),
        ),
      ]),
    );
  }

  Widget _today(Session s) {
    final st = _streak;
    Widget person(String initial, Color color, String name, int n) {
      final v = n.clamp(0, 3);
      return Expanded(
        child: Panel(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              InitialAvatar(letter: initial, color: color, size: 26),
              const SizedBox(width: 8),
              Expanded(child: Text(name, overflow: TextOverflow.ellipsis, style: inter(13, w: FontWeight.w600))),
            ]),
            const SizedBox(height: 8),
            Text('$v dari 3 tugas', style: inter(12, color: C.muted)),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(value: v / 3, minHeight: 8, backgroundColor: C.track, color: color),
            ),
          ]),
        ),
      );
    }

    return Row(children: [
      person(s.myInitial, C.violet, 'Kamu', st?.meActions ?? 0),
      const SizedBox(width: 10),
      person(s.partnerInitial, C.teal, s.partnerName, st?.partnerActions ?? 0),
    ]);
  }
}
