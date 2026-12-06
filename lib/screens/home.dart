import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../art/art.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/util.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'ktp.dart';
import 'minigame.dart';
import 'perjalanan.dart';

const _stageBg = {'pagi': Color(0xFFFFE6D2), 'siang': Color(0xFFDCEBFA), 'malam': C.night};

/// Lama animasi tiap aksi (ms), sama dengan desain.
const _durations = {
  'makan': 2400,
  'main': 2700,
  'elus': 2700,
  'tidur': 4500,
  'mandi': 2600,
  'musik': 2800,
  'jalan': 2800,
  'foto': 2600,
  'camilan': 2000,
  'sikat': 2400,
  'obat': 2200,
};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _idle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat(reverse: true);
  late final AnimationController _fx = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  String? _anim;
  String? _msg;
  bool _busy = false;
  String? _loadError;
  Timer? _msgTimer;
  Timer? _clock;
  Timer? _poll;
  StreamSubscription<RealtimeEvent>? _sub;
  DateTime _now = nowWib();

  Streak? _streak;
  MinigameToday? _mini;
  Journey? _journey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = nowWib());
    });
    _poll = Timer.periodic(const Duration(seconds: 30), (_) => SessionScope.read(context).refreshPet());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = SessionScope.read(context);
      _sub = s.events.listen(_onEvent);
      _loadPet();
      _loadExtras();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _msgTimer?.cancel();
    _clock?.cancel();
    _poll?.cancel();
    _idle.dispose();
    _fx.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      SessionScope.read(context).refreshPet();
      _loadExtras();
    }
  }

  Future<void> _loadPet() async {
    final s = SessionScope.read(context);
    if (s.pet != null) return;
    try {
      s.setPet(await s.api.getPet());
      if (mounted) setState(() => _loadError = null);
    } catch (e) {
      if (mounted) setState(() => _loadError = errorText(e));
    }
  }

  Future<void> _loadExtras() async {
    final api = SessionScope.read(context).api;
    try {
      final r = await api.streak();
      if (mounted) setState(() => _streak = r);
    } catch (_) {}
    try {
      final r = await api.minigameToday();
      if (mounted) setState(() => _mini = r);
    } catch (_) {}
    try {
      final r = await api.journey();
      if (mounted) setState(() => _journey = r);
    } catch (_) {}
  }

  void _onEvent(RealtimeEvent e) {
    final s = SessionScope.read(context);
    switch (e.type) {
      case 'pet.elus':
        if (e.by != s.myId) {
          _startAnim('elus');
          _say('${s.partnerName} mengelus ${s.petName}', 2700);
        }
        break;
      case 'minigame.team_score':
        _loadExtras();
        break;
      case 'journey.stop_reached':
        _loadExtras();
        break;
      case 'pet.updated':
        _loadExtras();
        break;
    }
  }

  // --------------------------------------------------------------- aksi rawat
  void _say(String text, int ms) {
    _msgTimer?.cancel();
    setState(() => _msg = text);
    _msgTimer = Timer(Duration(milliseconds: ms), () {
      if (mounted) setState(() => _msg = null);
    });
  }

  void _startAnim(String action) {
    final ms = _durations[action] ?? 2400;
    _fx.duration = Duration(milliseconds: ms);
    setState(() => _anim = action);
    _fx.forward(from: 0).whenComplete(() {
      if (mounted && _anim == action) setState(() => _anim = null);
    });
  }

  static const _careMsg = {
    'makan': 'Nyam nyam! Enak banget',
    'main': 'Tangkap bolanya!',
    'tidur': 'Ssst… sedang tidur',
    'mandi': 'Byur! Seger banget',
    'musik': 'La la la~ joget bareng!',
    'jalan': 'Jalan-jalan sore, asik!',
    'camilan': 'Kriuk kriuk',
    'sikat': 'Gigi kinclong!',
  };

  Future<void> _care(String action) async {
    if (_busy) return;
    final s = SessionScope.read(context);
    final st = s.pet;
    if (st == null) return;
    if (st.pet.sakit && const {'main', 'jalan', 'musik'}.contains(action)) {
      _say('Lagi sakit… istirahat dulu ya', 2200);
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await s.api.care(action);
      s.setPet(r.state);
      _startAnim(action);
      final nama = s.petName;
      var msg = switch (action) {
        'elus' => 'Getaran terkirim ke ${s.partnerName}',
        'foto' => 'Cekrek! Foto bareng $nama',
        'tidur' => 'Ssst… $nama lagi tidur',
        _ => _careMsg[action] ?? 'Yey!',
      };
      if (r.kmMaju > 0) msg = '$msg · +${r.kmMaju.toStringAsFixed(1)} km';
      _say(msg, _durations[action] ?? 2400);
      _loadExtras();
      if (r.posNama != null && mounted) {
        final hadiah = r.posHadiah == null ? '' : ' Hadiah baru masuk lemari.';
        showMsg(context, '${s.petName} sampai di ${r.posNama}!$hadiah');
      }
    } on ApiException catch (e) {
      if (e.code == 'PET_SICK') {
        _say('Lagi sakit… istirahat dulu ya', 2200);
      } else if (mounted) {
        showError(context, e);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _medicine() async {
    if (_busy) return;
    final s = SessionScope.read(context);
    final st = s.pet;
    if (st == null) return;
    if (!st.pet.sakit) {
      _say('Lagi sehat kok, gak perlu obat', 2000);
      return;
    }
    setState(() => _busy = true);
    _say('Aaa… buka mulutnya', 2200);
    _startAnim('obat');
    try {
      final r = await s.api.giveMedicine();
      await Future<void>.delayed(const Duration(milliseconds: 2200));
      s.setPet(r);
      _say('Sembuh! Makasih udah dirawat', 2400);
    } on ApiException catch (e) {
      if (mounted) {
        if (e.code == 'PET_NOT_SICK') {
          _say('Lagi sehat kok, gak perlu obat', 2000);
          s.refreshPet();
        } else {
          showError(context, e);
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openMore() {
    final s = SessionScope.read(context);
    final sick = s.pet?.pet.sakit ?? false;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final extras = <_Extra>[
          _Extra('mandi', 'Mandi', const Color(0xFF3B8FD9), '+2 Senang +10 Sehat', Icons.water_drop_rounded),
          _Extra('musik', 'Nyanyi', C.rose, '+10 Senang −3 Energi', Icons.music_note_rounded),
          _Extra('jalan', 'Jalan-jalan', const Color(0xFF1F7A6F), '+10 Senang −10 Energi', Icons.hiking_rounded),
          _Extra('foto', 'Foto bareng', C.primary, '+8 Senang', Icons.photo_camera_rounded),
          _Extra('camilan', 'Camilan', const Color(0xFFC9682F), '+10 Kenyang +8 Senang', Icons.cookie_rounded),
          _Extra('sikat', 'Sikat gigi', const Color(0xFF2A7FA8), '+4 Senang +6 Sehat', Icons.brush_rounded),
          _Extra('obat', 'Obat', C.danger, sick ? 'Sembuhkan sakit' : 'Lagi sehat', Icons.medication_rounded),
          _Extra('piknik', 'Piknik', const Color(0xFF8A7FA8), 'Terkunci · Lvl 6', Icons.shopping_basket_rounded, locked: true),
        ];
        return Container(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 24 + MediaQuery.of(ctx).padding.bottom),
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: C.lavDeep, borderRadius: BorderRadius.circular(999)))),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text('Aktivitas lain', style: fredoka(20))),
              IconButton(
                tooltip: 'Tutup',
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close_rounded),
                style: IconButton.styleFrom(backgroundColor: C.bg, fixedSize: const Size(44, 44)),
              ),
            ]),
            const SizedBox(height: 6),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.66,
              children: [
                for (final x in extras)
                  Semantics(
                    button: true,
                    label: '${x.label}, ${x.fx}',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: x.locked
                          ? null
                          : () {
                              Navigator.pop(ctx);
                              x.id == 'obat' ? _medicine() : _care(x.id);
                            },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                        decoration: BoxDecoration(color: x.locked ? C.track : C.bg, borderRadius: BorderRadius.circular(18)),
                        child: Column(children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(color: x.color, shape: BoxShape.circle),
                            child: Icon(x.icon, color: Colors.white, size: 20),
                          ),
                          const SizedBox(height: 6),
                          Text(x.label, textAlign: TextAlign.center, style: inter(12, w: FontWeight.w600, height: 1.2)),
                          const SizedBox(height: 4),
                          Text(x.fx,
                              textAlign: TextAlign.center,
                              style: inter(10, color: x.locked ? const Color(0xFF8A5A12) : C.muted, height: 1.25)),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text('Aktivitas yang sama di waktu yang sama efeknya makin kecil, jadi variasikan ya.', style: inter(12, color: C.muted)),
          ]),
        );
      },
    );
  }

  // ------------------------------------------------------------------ tampilan
  String _message(PetState st, String nama) {
    if (_msg != null) return _msg!;
    final p = st.pet;
    if (p.sakit) return 'Uhuk… $nama lagi sakit, kasih obat ya';
    if (p.makan < 25) return 'Laper banget… kasih makan dong';
    if (p.energi < 25) return 'Ngantuk… pengen bobo';
    if (p.senang < 25) return 'Bosen, ajak main yuk';
    switch (st.phase) {
      case 'pagi':
        return 'Selamat pagi! Sarapan yuk';
      case 'siang':
        return 'Siang! Main bentar yuk';
      default:
        return 'Malam… kangen kalian berdua';
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final st = s.pet;
    if (st == null) {
      return Scaffold(
        body: _loadError != null
            ? ErrorRetry(message: _loadError!, onRetry: () {
                setState(() => _loadError = null);
                _loadPet();
              })
            : const Center(child: CircularProgressIndicator(color: C.primary)),
      );
    }
    final nama = st.pet.nama;
    final days = daysUntil(s.me?.couple?.tglKetemuan) ?? _journey?.hariTersisa;
    final kota = (s.myCity != null && s.partnerCity != null) ? '${s.myCity} ↔ ${s.partnerCity}' : 'Beda kota, satu hati';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: C.primary,
          onRefresh: () async {
            await s.refreshPet();
            await _loadExtras();
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Peliharaan kalian', style: inter(13, color: C.muted)),
                      const SizedBox(height: 2),
                      Row(children: [
                        Flexible(child: Text(nama, overflow: TextOverflow.ellipsis, style: fredoka(30, w: FontWeight.w700))),
                        const SizedBox(width: 8),
                        Semantics(
                          button: true,
                          label: 'Lihat KTP $nama',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KtpScreen())),
                            child: Container(
                              height: 30,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(color: const Color(0xFFDCEBFA), borderRadius: BorderRadius.circular(999)),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.badge_outlined, size: 16, color: Color(0xFF1F4E8C)),
                                const SizedBox(width: 4),
                                Text('KTP', style: inter(12, w: FontWeight.w600, color: const Color(0xFF1F4E8C))),
                              ]),
                            ),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.local_fire_department_rounded, size: 18, color: C.orange),
                      const SizedBox(width: 6),
                      Text('${_streak?.current ?? 0} hari', style: fredoka(15)),
                    ]),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Row(children: [
                  SizedBox(
                    width: 50,
                    height: 28,
                    child: Stack(children: [
                      Positioned(left: 0, child: InitialAvatar(letter: s.myInitial, color: C.violet)),
                      Positioned(left: 22, child: InitialAvatar(letter: s.partnerInitial, color: C.teal)),
                    ]),
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text('Kamu & ${s.partnerName} · $kota', overflow: TextOverflow.ellipsis, style: inter(13, color: C.muted))),
                ]),
              ),
              _stage(st, s),
              _stats(st),
              _actions(),
              _links(days),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------- panggung
  Widget _stage(PetState st, dynamic s) {
    final night = st.phase == 'malam';
    final sleeping = _anim == 'tidur';
    final bg = _stageBg[st.phase] ?? C.lav;
    final levelColor = (night || sleeping) ? C.lav : C.sub;
    final m = _now.hour * 60 + _now.minute;
    final clock = '${(m ~/ 60).toString().padLeft(2, '0')}.${(m % 60).toString().padLeft(2, '0')} WIB';
    final phaseName = kapital(st.phase);
    final sick = st.pet.sakit;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      height: 276,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 800),
        color: bg,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth;
          return Stack(clipBehavior: Clip.hardEdge, children: [
            if (night && !sleeping) ..._stars(w),
            // efek animasi aksi
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _fx,
                builder: (_, __) => _effects(_anim, _fx.value, w, st),
              ),
            ),
            // hewan
            Positioned(
              left: 0,
              right: 0,
              bottom: 22,
              child: Center(child: _petWidget(st, sick)),
            ),
            // gelembung pesan
            Positioned(
              top: 20,
              left: 12,
              right: 12,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                  child: Text(_message(st, st.pet.nama), textAlign: TextAlign.center, style: inter(14, w: FontWeight.w500)),
                ),
              ),
            ),
            // fase + jam
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(999)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(night ? Icons.nightlight_round : (st.phase == 'siang' ? Icons.wb_sunny_outlined : Icons.wb_twilight_rounded),
                      size: 16, color: C.ink),
                  const SizedBox(width: 6),
                  Text('$phaseName · $clock', style: inter(12, w: FontWeight.w600)),
                ]),
              ),
            ),
            if (!sick)
              Positioned(
                right: 14,
                bottom: 18,
                child: Text('Lv ${st.pet.level}', style: fredoka(13, w: FontWeight.w500, color: levelColor)),
              )
            else
              Positioned(
                right: 12,
                bottom: 10,
                child: SizedBox(
                  height: 36,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _medicine,
                    icon: const Icon(Icons.medication_rounded, size: 18),
                    label: const Text('Kasih obat'),
                    style: FilledButton.styleFrom(
                      backgroundColor: C.danger,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: inter(13, w: FontWeight.w600),
                    ),
                  ),
                ),
              ),
          ]);
        }),
      ),
    );
  }

  List<Widget> _stars(double w) => [
        for (final p in [const Offset(34, 84), const Offset(300, 120), const Offset(270, 74)])
          Positioned(left: p.dx * w / 350, top: p.dy, child: Container(width: 3.5, height: 3.5, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))),
      ];

  Widget _petWidget(PetState st, bool sick) {
    final pet = DressedPet(species: st.pet.species, outfit: st.outfit, size: 190);
    return AnimatedBuilder(
      animation: Listenable.merge([_idle, _fx]),
      child: sick
          ? ColorFiltered(colorFilter: ColorFilter.matrix(_saturation(0.55)), child: pet)
          : pet,
      builder: (_, child) {
        final a = _anim;
        final t = _fx.value;
        double dy = 0, rot = 0, sx = 1, sy = 1;
        if (a == null) {
          if (sick) {
            rot = (_idle.value * 2 - 1) * 0.035;
          } else {
            dy = -8 * Curves.easeInOut.transform(_idle.value);
          }
        } else {
          switch (a) {
            case 'makan':
            case 'camilan':
              {
                final ph = math.sin(math.pi * ((t * 6) % 1));
                sx = 1 + 0.06 * ph;
                sy = 1 - 0.07 * ph;
              }
              break;
            case 'main':
            case 'jalan':
              {
                final ph = math.sin(math.pi * ((t * 4) % 1));
                dy = -30 * ph;
                sx = 1 - 0.03 * ph;
                sy = 1 + 0.04 * ph;
              }
              break;
            case 'elus':
            case 'mandi':
            case 'sikat':
              {
                final ph = (math.sin(t * 6 * 2 * math.pi) + 1) / 2;
                sx = 1 + 0.05 * ph;
                sy = 1 - 0.06 * ph;
              }
              break;
            case 'tidur':
              {
                final ph = math.sin(t * 2 * 2 * math.pi);
                sx = sy = 1 + 0.03 * ph;
              }
              break;
            case 'musik':
              rot = 0.1 * math.sin(t * 5 * 2 * math.pi);
              dy = -6 * math.sin(t * 5 * 2 * math.pi).abs();
              break;
            default:
              dy = -8 * Curves.easeInOut.transform(_idle.value);
          }
        }
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(
            angle: rot,
            alignment: Alignment.bottomCenter,
            child: Transform.scale(scaleX: sx, scaleY: sy, alignment: Alignment.bottomCenter, child: child),
          ),
        );
      },
    );
  }

  List<double> _saturation(double s) {
    const r = 0.2126, g = 0.7152, b = 0.0722;
    return [
      r + (1 - r) * s, g - g * s, b - b * s, 0, 0, //
      r - r * s, g + (1 - g) * s, b - b * s, 0, 0, //
      r - r * s, g - g * s, b + (1 - b) * s, 0, 0, //
      0, 0, 0, 1, 0,
    ];
  }

  // ------------------------------------------------------------- efek aksi
  double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  Widget _floater(IconData icon, Color c, double size, double x, double y, double t, double a, double b, {double rise = 90}) {
    final p = _seg(t, a, b);
    if (p <= 0 || p >= 1) return const SizedBox.shrink();
    final op = p < 0.2 ? p / 0.2 : (1 - p) / 0.8;
    return Positioned(
      left: x,
      top: y - rise * p,
      child: Opacity(opacity: op.clamp(0.0, 1.0), child: Transform.scale(scale: 0.5 + 0.6 * p, child: Icon(icon, size: size, color: c))),
    );
  }

  Widget _effects(String? a, double t, double w, PetState st) {
    if (a == null) return const SizedBox.shrink();
    final cx = w / 2;
    final children = <Widget>[];
    switch (a) {
      case 'makan':
      case 'camilan':
        children.add(Positioned(
          left: cx - 112,
          bottom: 22,
          child: Opacity(opacity: _seg(t, 0, 0.12), child: Icon(a == 'makan' ? Icons.rice_bowl_rounded : Icons.cookie_rounded, size: 38, color: const Color(0xFFC9682F))),
        ));
        for (var i = 0; i < 3; i++) {
          final p = _seg(t, 0.15 + i * 0.18, 0.5 + i * 0.18);
          if (p <= 0 || p >= 1) continue;
          children.add(Positioned(
            left: cx - 100 + 100 * p,
            bottom: 40 + 90 * math.sin(math.pi * p),
            child: Opacity(
              opacity: (1 - p).clamp(0.0, 1.0),
              child: Container(width: 12, height: 12, decoration: BoxDecoration(color: i.isEven ? const Color(0xFFA8541F) : const Color(0xFFC9682F), shape: BoxShape.circle)),
            ),
          ));
        }
        break;
      case 'main':
        final pMain = _seg(t, 0, 1);
        children.add(Positioned(
          left: w - (w + 60) * pMain,
          bottom: 34 + 70 * math.sin(math.pi * ((pMain * 4) % 1)),
          child: Transform.rotate(angle: pMain * 12, child: const Icon(Icons.sports_baseball_rounded, size: 38, color: C.orange)),
        ));
        children.add(_floater(Icons.star_rounded, C.gold, 18, cx - 80, 88, t, 0.1, 0.55));
        children.add(_floater(Icons.star_rounded, C.gold, 14, cx + 76, 104, t, 0.35, 0.8));
        break;
      case 'elus':
        for (var i = 0; i < 2; i++) {
          final p = _seg((t * 1.9 + i * 0.5) % 1.0, 0, 1);
          children.add(Positioned(
            left: cx - 80,
            top: 66,
            child: Opacity(
              opacity: (0.8 * (1 - p)).clamp(0.0, 1.0),
              child: Transform.scale(scale: 0.6 + 0.9 * p, child: Container(width: 160, height: 160, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.rose, width: 3)))),
            ),
          ));
        }
        final swayElus = math.sin(t * 6 * 2 * math.pi);
        children.add(Positioned(
          left: cx - 29 + 18 * swayElus,
          top: 46,
          child: Transform.rotate(angle: 2.6, child: const Icon(Icons.back_hand_rounded, size: 58, color: Colors.white)),
        ));
        children.add(_floater(Icons.favorite_rounded, C.rose, 22, cx - 60, 110, t, 0.1, 0.65));
        children.add(_floater(Icons.favorite_rounded, C.rose, 16, cx + 44, 100, t, 0.25, 0.8));
        children.add(_floater(Icons.favorite_rounded, C.rose, 20, cx - 6, 92, t, 0.4, 0.95));
        break;
      case 'tidur':
        children.add(Positioned.fill(child: ColoredBox(color: C.ink.withValues(alpha: 0.62 * _seg(t, 0, 0.18)))));
        children.add(Positioned(left: 28, top: 46, child: Opacity(opacity: _seg(t, 0, 0.15), child: const Icon(Icons.nightlight_round, size: 40, color: Color(0xFFF7DC7A)))));
        for (final p in [const Offset(300, 96), const Offset(262, 56), const Offset(40, 126)]) {
          children.add(Positioned(left: p.dx * w / 350, top: p.dy, child: Opacity(opacity: _seg(t, 0, 0.15), child: Container(width: 3.5, height: 3.5, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)))));
        }
        final up = Curves.easeOut.transform(_seg(t, 0, 0.15));
        children.add(Positioned(
          left: cx - 85,
          bottom: 22 - 50 * (1 - up),
          child: Container(
            width: 170,
            height: 74,
            decoration: const BoxDecoration(
              color: C.violet,
              border: Border(top: BorderSide(color: Color(0xFF9F86FF), width: 6)),
              borderRadius: BorderRadius.vertical(top: Radius.circular(34), bottom: Radius.circular(18)),
            ),
          ),
        ));
        for (var i = 0; i < 3; i++) {
          final p = _seg((t * 1.8 + i * 0.33) % 1.0, 0, 1);
          children.add(Positioned(
            left: cx + 52 + 34 * p,
            top: 94 - 84 * p,
            child: Opacity(
              opacity: p < 0.25 ? p / 0.25 : (1 - p) / 0.75,
              child: Text(i == 0 ? 'z' : 'Z', style: fredoka(16.0 + i * 6, w: FontWeight.w700, color: Colors.white)),
            ),
          ));
        }
        break;
      case 'mandi':
        for (var i = 0; i < 4; i++) {
          final p = _seg((t * 3.5 + i * 0.25) % 1.0, 0, 1);
          children.add(Positioned(
            left: cx - 50 + i * 34.0,
            top: 30 + 150 * p,
            child: Opacity(opacity: p < 0.15 ? p / 0.15 : (1 - p), child: Container(width: 3, height: 12, decoration: BoxDecoration(color: const Color(0xFF5AA9E0), borderRadius: BorderRadius.circular(2)))),
          ));
        }
        for (var i = 0; i < 3; i++) {
          final p = _seg((t * 1.6 + i * 0.33) % 1.0, 0, 1);
          children.add(Positioned(
            left: cx - 90 + i * 70.0,
            top: 190 - 90 * p,
            child: Opacity(
              opacity: (1 - p).clamp(0.0, 1.0),
              child: Container(width: 18, height: 18, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.6), border: Border.all(color: const Color(0xFF8CC8EE), width: 2))),
            ),
          ));
        }
        break;
      case 'musik':
        for (var i = 0; i < 4; i++) {
          children.add(_floater(i.isEven ? Icons.music_note_rounded : Icons.music_note_outlined, C.rose, 22, cx - 100 + i * 62.0, 130, (t * 2.2 + i * 0.25) % 1.0, 0, 1));
        }
        break;
      case 'jalan':
        final off = (t * 12 * 40) % 40;
        children.add(Positioned(
          left: -40 - off + 40,
          bottom: 40,
          child: Row(children: [for (var i = 0; i < 12; i++) Container(width: 20, height: 4, margin: const EdgeInsets.only(right: 20), color: const Color(0xFFB9AEE3))]),
        ));
        final pJalan = _seg(t, 0, 1);
        children.add(Positioned(
          left: w - (w + 80) * pJalan,
          bottom: 44,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 34, decoration: const BoxDecoration(color: Color(0xFF5C9B4A), shape: BoxShape.circle)),
            Container(width: 6, height: 26, color: const Color(0xFF9C6A42)),
          ]),
        ));
        break;
      case 'foto':
        children.add(Positioned.fill(child: ColoredBox(color: Colors.white.withValues(alpha: (1 - _seg(t, 0, 0.2)).clamp(0.0, 1.0)))));
        final pop = Curves.easeOutBack.transform(_seg(t, 0.15, 0.4));
        children.add(Positioned(
          right: 14,
          top: 66,
          child: Transform.rotate(
            angle: 0.1,
            child: Transform.scale(
              scale: pop,
              child: Container(
                width: 76,
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6), boxShadow: [BoxShadow(color: C.ink.withValues(alpha: 0.2), blurRadius: 16, offset: const Offset(0, 6))]),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 64,
                    height: 58,
                    color: _stageBg[st.phase],
                    alignment: Alignment.bottomCenter,
                    child: FittedBox(fit: BoxFit.cover, alignment: Alignment.bottomCenter, child: DressedPet(species: st.pet.species, outfit: st.outfit, size: 64)),
                  ),
                  const SizedBox(height: 2),
                  Text('Foto bareng', style: inter(9, w: FontWeight.w600, color: C.sub)),
                ]),
              ),
            ),
          ),
        ));
        break;
      case 'sikat':
        final swaySikat = math.sin(t * 10 * 2 * math.pi);
        children.add(Positioned(left: cx + 4 + 12 * swaySikat, top: 146, child: Transform.rotate(angle: -0.1 + 0.1 * swaySikat, child: const Icon(Icons.brush_rounded, size: 44, color: Color(0xFF2A7FA8)))));
        children.add(_floater(Icons.auto_awesome_rounded, C.gold, 16, cx - 50, 132, t, 0.25, 0.8));
        children.add(_floater(Icons.auto_awesome_rounded, C.gold, 12, cx + 16, 124, t, 0.5, 1.0));
        break;
      case 'obat':
        final pObat = _seg(t, 0, 0.45);
        children.add(Positioned(
          left: cx + 20 + 80 * (1 - Curves.easeOut.transform(pObat)),
          top: 70,
          child: Opacity(opacity: pObat, child: Transform.rotate(angle: -0.5, child: const Icon(Icons.medication_rounded, size: 46, color: C.danger))),
        ));
        break;
    }
    return Stack(clipBehavior: Clip.hardEdge, children: children);
  }

  // ------------------------------------------------------------------ status
  Widget _stats(PetState st) {
    final p = st.pet;
    final healthChip = p.sehat < 30
        ? ('Sakit', C.danger, const Color(0xFFFCE4E2))
        : (p.sehat < 60 ? ('Kurang fit', const Color(0xFF8A5A12), const Color(0xFFFBF0C9)) : ('Sehat', const Color(0xFF1F7A4D), const Color(0xFFDDF3E6)));
    final healthColor = p.sehat < 30 ? C.dangerBar : (p.sehat < 60 ? const Color(0xFFE0A21F) : const Color(0xFF2F9E5B));

    Widget bar(double v, Color c) => ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 10,
            color: C.track,
            alignment: Alignment.centerLeft,
            child: AnimatedFractionallySizedBox(
              alignment: Alignment.centerLeft,
              duration: const Duration(milliseconds: 400),
              widthFactor: (v / 100).clamp(0.0, 1.0),
              heightFactor: 1,
              child: DecoratedBox(decoration: BoxDecoration(color: v < 25 ? C.dangerBar : c, borderRadius: BorderRadius.circular(999))),
            ),
          ),
        );

    Widget row(String label, String key, double v, Color color) {
      return Column(children: [
        Row(children: [
          Expanded(child: Text(label, style: inter(13, w: FontWeight.w600))),
          for (final ph in const [('pagi', 'P'), ('siang', 'S'), ('malam', 'M')])
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: _slot(ph.$2, st.slots[ph.$1]?.of(key) ?? false, st.phase == ph.$1, color, '${kapital(ph.$1)}: ${(st.slots[ph.$1]?.of(key) ?? false) ? 'sudah dirawat' : 'belum'}'),
            ),
          SizedBox(
            width: 44,
            child: Text('${v.round()}%', textAlign: TextAlign.right, style: inter(13, w: FontWeight.w600, color: v < 25 ? C.danger : C.muted)),
          ),
        ]),
        const SizedBox(height: 5),
        bar(v, color),
      ]);
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
      child: Column(children: [
        Column(children: [
          Row(children: [
            Expanded(child: Text('Kesehatan', style: inter(13, w: FontWeight.w600))),
            Container(
              height: 20,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: healthChip.$3, borderRadius: BorderRadius.circular(999)),
              child: Text(healthChip.$1, style: inter(11, w: FontWeight.w700, color: healthChip.$2)),
            ),
            SizedBox(
              width: 44,
              child: Text('${p.sehat.round()}%', textAlign: TextAlign.right, style: inter(13, w: FontWeight.w600, color: p.sehat < 30 ? C.danger : C.muted)),
            ),
          ]),
          const SizedBox(height: 5),
          bar(p.sehat, healthColor),
        ]),
        const SizedBox(height: 8),
        row('Kenyang', 'makan', p.makan, C.orange),
        const SizedBox(height: 8),
        row('Senang', 'senang', p.senang, C.violet),
        const SizedBox(height: 8),
        row('Energi', 'energi', p.energi, C.teal),
      ]),
    );
  }

  Widget _slot(String k, bool ok, bool now, Color color, String title) {
    return Tooltip(
      message: title,
      child: Container(
        width: 20,
        height: 20,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ok ? color : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: ok ? color : (now ? color : C.lav), width: 2),
        ),
        child: Text(k, style: inter(10, w: FontWeight.w700, color: ok ? Colors.white : C.muted)),
      ),
    );
  }

  // ------------------------------------------------------------- tombol aksi
  Widget _actions() {
    Widget btn(String label, Color color, IconData icon, VoidCallback f) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Semantics(
              button: true,
              label: label,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: f,
                child: Container(
                  height: 66,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Container(width: 34, height: 34, decoration: BoxDecoration(color: color, shape: BoxShape.circle), child: Icon(icon, color: Colors.white, size: 18)),
                    const SizedBox(height: 4),
                    Text(label, style: inter(11, w: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(children: [
        btn('Makan', C.orange, Icons.rice_bowl_rounded, () => _care('makan')),
        btn('Main', C.violet, Icons.sports_baseball_rounded, () => _care('main')),
        btn('Elus', C.rose, Icons.back_hand_rounded, () => _care('elus')),
        btn('Tidur', C.teal, Icons.bedtime_rounded, () => _care('tidur')),
        btn('Lainnya', C.ink, Icons.apps_rounded, _openMore),
      ]),
    );
  }

  Widget _links(int? days) {
    final km = _journey?.progressKm;
    final skor = _mini == null ? '—' : '${_mini!.skorTim}/${_mini!.target}';
    Widget card({required Color bg, required Color iconBg, required Color iconColor, required IconData icon, required String title, required String sub, required Color titleColor, required Color subColor, required VoidCallback onTap}) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                Container(width: 36, height: 36, decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: iconColor, size: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: inter(13, w: FontWeight.w700, color: titleColor)),
                    Text(sub, overflow: TextOverflow.ellipsis, style: inter(11, color: subColor)),
                  ]),
                ),
              ]),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Row(children: [
        card(
          bg: C.ink,
          iconBg: C.gold,
          iconColor: C.ink,
          icon: Icons.sports_esports_rounded,
          title: 'Mini game',
          sub: 'Skor tim $skor',
          titleColor: Colors.white,
          subColor: const Color(0xFFCFC6EE),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MiniGameScreen())).then((_) => _loadExtras()),
        ),
        const SizedBox(width: 10),
        card(
          bg: Colors.white,
          iconBg: C.mintBg,
          iconColor: const Color(0xFF1F7A6F),
          icon: Icons.map_outlined,
          title: 'Perjalanan',
          sub: '${km == null ? '—' : km.round()} km · ${hLabel(days)}',
          titleColor: C.ink,
          subColor: C.muted,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PerjalananScreen())).then((_) => _loadExtras()),
        ),
      ]),
    );
  }
}

class _Extra {
  final String id, label, fx;
  final Color color;
  final IconData icon;
  final bool locked;
  _Extra(this.id, this.label, this.color, this.fx, this.icon, {this.locked = false});
}
