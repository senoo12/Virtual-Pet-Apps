import 'dart:async';

import 'package:flutter/material.dart';

import '../art/art.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/util.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PerjalananScreen extends StatefulWidget {
  const PerjalananScreen({super.key});
  @override
  State<PerjalananScreen> createState() => _PerjalananScreenState();
}

class _PerjalananScreenState extends State<PerjalananScreen> {
  Journey? _j;
  String? _error;
  StreamSubscription<RealtimeEvent>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sub = SessionScope.read(context).events.listen((e) {
        if (e.type == 'pet.updated' || e.type == 'journey.stop_reached') _load();
      });
      _load();
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final j = await SessionScope.read(context).api.journey();
      if (mounted) {
        setState(() {
          _j = j;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted && _j == null) setState(() => _error = errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final j = _j;
    final days = daysUntil(s.me?.couple?.tglKetemuan) ?? j?.hariTersisa;
    return Scaffold(
      body: SafeArea(
        child: j == null
            ? (_error != null
                ? Column(children: [Padding(padding: const EdgeInsets.all(12), child: Align(alignment: Alignment.centerLeft, child: const BackCircle())), Expanded(child: ErrorRetry(message: _error!, onRetry: _load))])
                : const Center(child: CircularProgressIndicator(color: C.primary)))
            : RefreshIndicator(
                color: C.primary,
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    Row(children: [
                      const BackCircle(),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${s.petName} jalan menuju ${s.partnerName}', style: inter(13, color: C.muted)),
                          Text('Perjalanan ${s.petName}', style: fredoka(24, w: FontWeight.w700)),
                        ]),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(999)),
                        child: Text(hLabel(days), style: fredoka(14, color: Colors.white)),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    _progress(j, s),
                    const SizedBox(height: 14),
                    _map(j, s),
                    const SizedBox(height: 14),
                    _info(j, s),
                    ..._postcards(j, s),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _progress(Journey j, Session s) {
    return Panel(
      radius: 24,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${j.progressKm.round()} km', style: fredoka(32, w: FontWeight.w700)),
          const SizedBox(width: 8),
          Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('dari ${j.totalKm.round()} km', style: inter(13, color: C.muted))),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(value: j.fraction, minHeight: 12, backgroundColor: C.track, color: C.teal),
        ),
        const SizedBox(height: 8),
        Text(
          j.status == 'tiba' || j.status == 'selesai'
              ? '${s.petName} sudah sampai di rumah ${s.partnerName}!'
              : '${s.petName} sampai pas hari ketemuan kalau kalian rawat bareng tiap hari',
          style: inter(12, color: C.muted, height: 1.4),
        ),
      ]),
    );
  }

  /// Jalur vertikal: kota asal -> 3 pos -> kota tujuan, dengan hewan di posisi progres.
  Widget _map(Journey j, Session s) {
    const h = 420.0;
    const top = 28.0;
    const bottom = 28.0;
    final line = h - top - bottom;
    double y(double f) => top + line * f;

    Widget node(double f, {required Widget dot, required Widget label}) => Positioned(
          top: y(f) - 16,
          left: 0,
          right: 0,
          child: Row(children: [
            const SizedBox(width: 22),
            SizedBox(width: 32, height: 32, child: Center(child: dot)),
            const SizedBox(width: 12),
            Expanded(child: label),
          ]),
        );

    Widget stopDot(bool got) => Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: got ? C.teal : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: got ? C.teal : const Color(0xFFB9AEE3), width: 3),
          ),
          child: got ? const Icon(Icons.check_rounded, size: 12, color: Colors.white) : null,
        );

    final stops = [...j.stops]..sort((a, b) => a.persen.compareTo(b.persen));
    final from = (j.dariKota ?? s.myCity ?? 'Rumahmu');
    final to = (j.keKota ?? s.partnerCity);

    return Container(
      height: h,
      decoration: BoxDecoration(color: C.mintBg, borderRadius: BorderRadius.circular(24)),
      child: Stack(children: [
        Positioned(left: 22 + 16 - 2, top: y(0), height: line, child: Container(width: 4, decoration: BoxDecoration(color: const Color(0xFFB9AEE3), borderRadius: BorderRadius.circular(2)))),
        Positioned(
          left: 22 + 16 - 2,
          top: y(0),
          height: line * j.fraction,
          child: Container(width: 4, decoration: BoxDecoration(color: C.teal, borderRadius: BorderRadius.circular(2))),
        ),
        node(0, dot: const Icon(Icons.home_rounded, color: C.primary, size: 26), label: Text(from, style: inter(14, w: FontWeight.w700))),
        for (final st in stops)
          node(
            st.persen / 100,
            dot: stopDot(st.tercapaiAt != null),
            label: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(st.nama, style: inter(13, w: FontWeight.w700)),
              Text(st.hadiahItem == null ? 'Pos ${st.persen}%' : 'Hadiah: ${_namaItem(st.hadiahItem!)}', style: inter(11, color: C.muted)),
            ]),
          ),
        node(
          1,
          dot: const Icon(Icons.favorite_rounded, color: C.rose, size: 26),
          label: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(to == null ? 'Rumah ${s.partnerName}' : 'Rumah ${s.partnerName}, $to', style: inter(14, w: FontWeight.w700)),
            Text('Tiba ${hLabel(daysUntil(s.me?.couple?.tglKetemuan) ?? j.hariTersisa)}', style: inter(11, color: C.muted)),
          ]),
        ),
        Positioned(
          right: 14,
          top: y(j.fraction) - 52,
          child: PetView(species: s.species, skin: s.pet?.outfit.skin ?? 'asli', size: 64),
        ),
      ]),
    );
  }

  String _namaItem(String id) => kapital(id.replaceAll('_', ' '));

  Widget _info(Journey j, Session s) {
    Widget box(String big, String small) => Expanded(
          child: Panel(
            radius: 18,
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(big, style: fredoka(16)),
              const SizedBox(height: 2),
              Text(small, style: inter(12, color: C.muted, height: 1.35)),
            ]),
          ),
        );
    final telat = j.statusJadwal.startsWith('telat');
    final n = RegExp(r'\d+').firstMatch(j.statusJadwal)?.group(0);
    return Row(children: [
      box('${j.kmPerHari.toStringAsFixed(1)} km/hari', 'isi P·S·M tiap status biar ${s.petName} jalan sesuai jadwal'),
      const SizedBox(width: 10),
      box(telat ? 'Telat ${n ?? ''} hari' : 'Sesuai jadwal', telat ? 'Rawat lebih sering supaya ${s.petName} kekejar' : '${s.petName} tiba tepat di hari ketemuan'),
    ]);
  }

  List<Widget> _postcards(Journey j, Session s) {
    final cards = j.stops.where((t) => t.tercapaiAt != null && (t.kartuPos ?? '').isNotEmpty).toList();
    if (cards.isEmpty) return const [];
    final last = cards.last;
    return [
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFFFBF0C9), borderRadius: BorderRadius.circular(18)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.mail_outline_rounded, color: Color(0xFF8A5A12)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Kartu pos dari ${s.petName}', style: inter(13, w: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('"${last.kartuPos}"', style: inter(13, height: 1.4)),
            ]),
          ),
        ]),
      ),
    ];
  }
}
