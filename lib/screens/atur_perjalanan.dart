import 'package:flutter/material.dart';

import '../art/art.dart';
import '../core/util.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Langkah 3: nama, kota, jarak, tanggal ketemuan, dan pengingat. Menetaskan pet.
class AturPerjalananScreen extends StatefulWidget {
  const AturPerjalananScreen({super.key, required this.species, required this.onBack});
  final String species;
  final VoidCallback onBack;
  @override
  State<AturPerjalananScreen> createState() => _AturPerjalananScreenState();
}

class _AturPerjalananScreenState extends State<AturPerjalananScreen> {
  final _nama = TextEditingController(text: 'Mochi');
  final _kotaku = TextEditingController();
  final _kotadia = TextEditingController();
  final _jarak = TextEditingController();
  DateTime? _tgl;
  String _pengingat = 'pagi';
  bool _busy = false;
  Map<String, String> _fieldErr = {};

  @override
  void dispose() {
    _nama.dispose();
    _kotaku.dispose();
    _kotadia.dispose();
    _jarak.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = nowWib();
    final first = DateTime(today.year, today.month, today.day).add(const Duration(days: 1));
    final d = await showDatePicker(
      context: context,
      initialDate: _tgl ?? first.add(const Duration(days: 29)),
      firstDate: first,
      lastDate: first.add(const Duration(days: 365 * 3)),
      helpText: 'Kapan ketemuan berikutnya?',
    );
    if (d != null) setState(() => _tgl = d);
  }

  Future<void> _submit() async {
    final s = SessionScope.read(context);
    final nama = _nama.text.trim();
    final jarak = double.tryParse(_jarak.text.trim().replaceAll(',', '.'));
    final err = <String, String>{};
    if (nama.isEmpty) err['nama'] = 'Nama belum diisi';
    if (_kotaku.text.trim().isEmpty) err['kota_a'] = 'Isi kotamu';
    if (_kotadia.text.trim().isEmpty) err['kota_b'] = 'Isi kota pasangan';
    if (jarak == null || jarak <= 0) err['jarak_km'] = 'Isi jarak dalam km';
    if (_tgl == null) err['tgl'] = 'Pilih tanggal ketemuan';
    if (err.isNotEmpty) {
      setState(() => _fieldErr = err);
      return;
    }
    setState(() {
      _fieldErr = {};
      _busy = true;
    });
    try {
      // Pembuat kode = pengguna A, jadi "kotamu" = kota_a.
      final st = await s.api.hatchPet(
        species: widget.species,
        nama: nama,
        kotaA: _kotaku.text.trim(),
        kotaB: _kotadia.text.trim(),
        jarakKm: jarak!,
        tglKetemuan: ymd(_tgl!),
        pengingat: _pengingat,
      );
      await s.onHatched(st);
    } catch (e) {
      if (mounted) {
        showError(context, e);
        setState(() => _busy = false);
      }
    }
  }

  InputDecoration _dec(String? hint, String? err) => InputDecoration(
        hintText: hint,
        errorText: err,
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.lav, width: 1.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.primary, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.dangerBar, width: 1.5)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.dangerBar, width: 1.5)),
      );

  Widget _label(String t) => Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(t, style: inter(13, w: FontWeight.w600)));

  @override
  Widget build(BuildContext context) {
    final nama = _nama.text.trim().isEmpty ? 'peliharaan' : _nama.text.trim();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            const StepBar(step: 3),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Langkah 3 dari 3', style: inter(13, color: C.muted)),
                        const SizedBox(height: 2),
                        Text('Sedikit lagi', style: fredoka(28, w: FontWeight.w700)),
                      ]),
                    ),
                    PetView(species: widget.species, size: 72),
                  ]),
                  const SizedBox(height: 14),
                  _label('Nama peliharaan'),
                  TextField(
                    controller: _nama,
                    maxLength: 16,
                    onChanged: (_) => setState(() {}),
                    decoration: _dec(null, _fieldErr['nama']).copyWith(counterText: ''),
                  ),
                  const SizedBox(height: 6),
                  Text('Nama dan data lain di KTP bisa diubah kalian berdua kapan aja.', style: inter(12, color: C.muted)),
                  const SizedBox(height: 14),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _label('Kotamu'),
                        TextField(controller: _kotaku, maxLength: 60, decoration: _dec('Mis. Jakarta', _fieldErr['kota_a']).copyWith(counterText: '')),
                      ]),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        _label('Kota pasangan'),
                        TextField(controller: _kotadia, maxLength: 60, decoration: _dec('Mis. Surabaya', _fieldErr['kota_b']).copyWith(counterText: '')),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  _label('Jarak kalian (km)'),
                  TextField(
                    controller: _jarak,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: _dec('Mis. 780', _fieldErr['jarak_km']),
                  ),
                  const SizedBox(height: 6),
                  Text('Jadi panjang perjalanan $nama menuju pasanganmu.', style: inter(12, color: C.muted)),
                  const SizedBox(height: 14),
                  _label('Kapan ketemuan berikutnya?'),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: _dec(null, _fieldErr['tgl']),
                      child: Row(children: [
                        Expanded(
                          child: Text(
                            _tgl == null ? 'Pilih tanggal' : tglPendek(_tgl),
                            style: inter(15, color: _tgl == null ? C.muted : C.ink),
                          ),
                        ),
                        const Icon(Icons.calendar_today_rounded, size: 18, color: C.muted),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Jadi garis finis perjalanan $nama. Bisa diubah nanti.', style: inter(12, color: C.muted)),
                  const SizedBox(height: 14),
                  _label('Ingatkan rawat $nama'),
                  Row(children: [
                    for (final t in const ['pagi', 'siang', 'malam']) ...[
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _pengingat = t),
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _pengingat == t ? C.primary : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: _pengingat == t ? C.primary : C.lav, width: 1.5),
                            ),
                            child: Text(kapital(t), style: inter(14, w: FontWeight.w600, color: _pengingat == t ? Colors.white : C.ink)),
                          ),
                        ),
                      ),
                      if (t != 'malam') const SizedBox(width: 8),
                    ],
                  ]),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Column(children: [
                PrimaryButton(label: 'Mulai rawat bareng', loading: _busy, onPressed: _submit),
                GhostButton(label: 'Kembali', onPressed: _busy ? null : widget.onBack),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
