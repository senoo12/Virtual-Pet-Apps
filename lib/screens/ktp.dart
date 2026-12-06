import 'package:flutter/material.dart';

import '../art/art.dart';
import '../core/api.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/util.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _card = Color(0xFFD6E6F8);
const _head = Color(0xFF2F5FA6);
const _label = Color(0xFF3A5A86);

String _stage(int level) {
  if (level <= 2) return 'Bayi';
  if (level == 3) return 'Anak';
  if (level <= 6) return 'Remaja';
  return 'Dewasa';
}

class KtpScreen extends StatefulWidget {
  const KtpScreen({super.key});
  @override
  State<KtpScreen> createState() => _KtpScreenState();
}

class _KtpScreenState extends State<KtpScreen> {
  bool _front = true;
  bool _edit = false;
  bool _saving = false;
  Journey? _journey;
  KtpChange? _last;
  Map<String, String> _err = {};

  final _nama = TextEditingController();
  final _tempat = TextEditingController();
  final _sifat = TextEditingController();
  final _camilan = TextEditingController();
  final _hobi = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    for (final c in [_nama, _tempat, _sifat, _camilan, _hobi]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final s = SessionScope.read(context);
    s.refreshPet();
    try {
      final j = await s.api.journey();
      if (mounted) setState(() => _journey = j);
    } catch (_) {}
    try {
      final h = await s.api.ktpHistory();
      if (mounted && h.isNotEmpty) setState(() => _last = h.first);
    } catch (_) {}
  }

  void _startEdit(Pet p) {
    _nama.text = p.nama;
    _tempat.text = p.tempatMenetas ?? '';
    _sifat.text = p.sifat ?? speciesShortTrait[p.species] ?? '';
    _camilan.text = p.golCamilan;
    _hobi.text = p.hobi;
    setState(() {
      _edit = true;
      _front = true;
      _err = {};
    });
  }

  Future<void> _save(Pet p) async {
    final s = SessionScope.read(context);
    if (_nama.text.trim().isEmpty) {
      setState(() => _err = {'nama': 'Nama belum diisi'});
      return;
    }
    // Kirim hanya kolom yang berubah (server mencatat tiap perubahan di riwayat).
    final body = <String, String>{};
    void diff(String key, String now, String? old) {
      if (now.trim() != (old ?? '')) body[key] = now.trim();
    }

    diff('nama', _nama.text, p.nama);
    diff('tempat_menetas', _tempat.text, p.tempatMenetas);
    diff('sifat', _sifat.text, p.sifat ?? speciesShortTrait[p.species]);
    diff('gol_camilan', _camilan.text, p.golCamilan);
    diff('hobi', _hobi.text, p.hobi);
    if (body.isEmpty) {
      setState(() => _edit = false);
      return;
    }
    setState(() => _saving = true);
    try {
      await s.api.updateKtp(body);
      await s.refreshPet();
      await _load();
      if (mounted) setState(() => _edit = false);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _err = e.fields);
        showError(context, e);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final st = s.pet;
    if (st == null) return const Scaffold(body: Center(child: CircularProgressIndicator(color: C.primary)));
    final p = st.pet;

    String lastBy = '—';
    if (p.ktpUpdatedBy != null) lastBy = p.ktpUpdatedBy == s.myId ? 'kamu' : s.partnerName;
    final lastWhen = p.ktpUpdatedAt == null ? '' : ', ${waktuRelatif(p.ktpUpdatedAt)}';

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(children: [
              const BackCircle(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Kartu Tanda Peliharaan', style: inter(13, color: C.muted)),
                  Text('KTP ${p.nama}', style: fredoka(26, w: FontWeight.w700)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: C.lav, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                _tab('Depan', _front, () => setState(() => _front = true)),
                _tab('Belakang', !_front, () => setState(() => _front = false)),
              ]),
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: _front ? _depan(st, s) : _belakang(st, s)),
            const SizedBox(height: 16),
            if (!_edit)
              Panel(
                padding: const EdgeInsets.all(14),
                radius: 20,
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Data diri ${p.nama}', style: inter(14, w: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('Bisa diubah kalian berdua · terakhir oleh $lastBy$lastWhen', style: inter(12, color: C.muted, height: 1.4)),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () => _startEdit(p),
                    style: FilledButton.styleFrom(backgroundColor: C.primary, minimumSize: const Size(0, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: const Text('Ubah data'),
                  ),
                ]),
              )
            else
              _form(p),
          ],
        ),
      ),
    );
  }

  Widget _tab(String label, bool on, VoidCallback f) => Expanded(
        child: GestureDetector(
          onTap: f,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: on ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(10)),
            child: Text(label, style: inter(14, w: FontWeight.w600, color: on ? C.ink : C.sub)),
          ),
        ),
      );

  Widget _depan(PetState st, Session s) {
    final p = st.pet;
    final tempat = (p.tempatMenetas ?? '').isEmpty ? (s.me?.couple?.kotaA ?? '—') : p.tempatMenetas!;
    final sifat = (p.sifat ?? '').isEmpty ? (speciesShortTrait[p.species] ?? '—') : p.sifat!;
    TableRow row(String k, String v, {bool bold = false}) => TableRow(children: [
          Padding(padding: const EdgeInsets.only(bottom: 5, right: 8), child: Text(k, style: inter(11, color: _label, height: 1.3))),
          Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(v, style: inter(11, w: bold ? FontWeight.w700 : FontWeight.w400, height: 1.3))),
        ]);
    final born = p.bornAt == null ? '—' : tglPendek(p.bornAt);
    final bornShort = p.bornAt == null ? '' : () {
      final w = toWib(p.bornAt!);
      return '${w.day}-${w.month}-${w.year}';
    }();
    return Container(
      key: const ValueKey('depan'),
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: const Color(0xFF1F4E8C).withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 10))]),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        Container(
          color: _head,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            Expanded(child: Text('KARTU TANDA PELIHARAAN', style: inter(10, w: FontWeight.w700, color: Colors.white).copyWith(letterSpacing: 1.2))),
            const Icon(Icons.pets_rounded, size: 16, color: Colors.white),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Table(
                columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth()},
                children: [
                  row('No. Pet', p.noPet, bold: true),
                  row('Nama', p.nama.toUpperCase(), bold: true),
                  row('Jenis', speciesNames[p.species] ?? p.species),
                  row('Menetas', '$tempat, $born'),
                  row('Orang tua', 'Kamu & ${s.partnerName}'),
                  row('Sifat', sifat),
                  row('Gol. camilan', p.golCamilan.isEmpty ? '—' : p.golCamilan),
                  row('Hobi', p.hobi.isEmpty ? '—' : p.hobi),
                  row('Status', 'Dirawat bareng'),
                  row('Berlaku', 'SEUMUR HIDUP', bold: true),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 96,
              child: Column(children: [
                Container(
                  width: 96,
                  height: 116,
                  decoration: BoxDecoration(color: const Color(0xFFE8505B), borderRadius: BorderRadius.circular(8)),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.bottomCenter,
                  child: FittedBox(fit: BoxFit.fitWidth, child: DressedPet(species: p.species, outfit: st.outfit, size: 100)),
                ),
                const SizedBox(height: 6),
                Text('$tempat, $bornShort', textAlign: TextAlign.center, style: inter(9, color: _label)),
                const SizedBox(height: 6),
                const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.fingerprint_rounded, size: 22, color: Color(0xFF7A5AF8)),
                  SizedBox(width: 4),
                  Icon(Icons.fingerprint_rounded, size: 22, color: Color(0xFF2A9D8F)),
                ]),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _belakang(PetState st, Session s) {
    final p = st.pet;
    final days = p.bornAt == null ? 0 : (nowWib().difference(toWib(p.bornAt!)).inDays + 1);
    final stops = _journey?.stops ?? const <JourneyStop>[];
    Widget stat(String big, String small) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text(big, style: fredoka(20, w: FontWeight.w700)),
              Text(small, style: inter(10, color: _label)),
            ]),
          ),
        );
    Widget stamp(String text, bool got) => Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: got ? Colors.white : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: got ? _head : const Color(0xFFB7C8E0), width: 2),
          ),
          child: Transform.rotate(
            angle: got ? -0.14 : 0,
            child: Text(text.toUpperCase(), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: inter(9, w: got ? FontWeight.w700 : FontWeight.w400, color: got ? _head : const Color(0xFF5E7699), height: 1.1)),
          ),
        );
    final nextBday = p.bornAt == null ? '—' : () {
      final w = toWib(p.bornAt!);
      final n = nowWib();
      var y = n.year;
      if (DateTime(y, w.month, w.day).isBefore(DateTime(n.year, n.month, n.day))) y++;
      return '${w.day} ${['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'][w.month - 1]} $y';
    }();
    return Container(
      key: const ValueKey('belakang'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: const Color(0xFF1F4E8C).withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 10))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('CATATAN TUMBUH KEMBANG', style: inter(10, w: FontWeight.w700, color: _head).copyWith(letterSpacing: 1.2)),
        const SizedBox(height: 10),
        Row(children: [
          stat('Lv ${p.level}', _stage(p.level)),
          const SizedBox(width: 8),
          stat('$days', 'hari dirawat'),
          const SizedBox(width: 8),
          stat(_journey == null ? '—' : '${_journey!.progressKm.round()}', 'km ditempuh'),
        ]),
        const SizedBox(height: 12),
        Text('Cap pos perjalanan', style: inter(11, w: FontWeight.w700, color: _head)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in stops) stamp(t.nama, t.tercapaiAt != null),
          stamp('Rumah ${s.partnerName}', _journey?.status == 'tiba' || _journey?.status == 'selesai'),
        ]),
        const SizedBox(height: 10),
        Text('Ulang tahun menetas berikutnya: $nextBday', style: inter(10, color: _label)),
      ]),
    );
  }

  Widget _form(Pet p) {
    Widget field(String label, TextEditingController c, {String? err, int max = 60}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: inter(13, w: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: c,
              maxLength: max,
              decoration: InputDecoration(
                counterText: '',
                errorText: err,
                filled: true,
                fillColor: C.bg,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ]),
        );
    return Panel(
      padding: const EdgeInsets.all(16),
      radius: 22,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        field('Nama', _nama, err: _err['nama'], max: 16),
        field('Tempat menetas', _tempat, err: _err['tempat_menetas']),
        field('Sifat', _sifat, err: _err['sifat']),
        field('Gol. camilan', _camilan, err: _err['gol_camilan'], max: 40),
        field('Hobi', _hobi, err: _err['hobi']),
        Text('Perubahan langsung kelihatan di HP ${SessionScope.read(context).partnerName} juga.', style: inter(12, color: C.muted)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: _saving ? null : () => setState(() => _edit = false), child: const Text('Batal'))),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: PrimaryButton(label: 'Simpan', loading: _saving, onPressed: () => _save(p), height: 48)),
        ]),
      ]),
    );
  }
}
