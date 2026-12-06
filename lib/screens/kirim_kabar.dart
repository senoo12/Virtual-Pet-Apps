import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../art/art.dart';
import '../core/models.dart';
import '../core/util.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _moods = ['senang', 'kangen', 'capek', 'sibuk', 'semangat'];

class KirimKabarScreen extends StatefulWidget {
  const KirimKabarScreen({super.key, this.prompt});
  final DailyPrompt? prompt;
  @override
  State<KirimKabarScreen> createState() => _KirimKabarScreenState();
}

class _KirimKabarScreenState extends State<KirimKabarScreen> {
  final _picker = ImagePicker();
  final _caption = TextEditingController();
  XFile? _foto;
  XFile? _selfie;
  Uint8List? _fotoBytes;
  Uint8List? _selfieBytes;
  String? _mood;
  bool _busy = false;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick({required ImageSource source, required bool selfie}) async {
    try {
      final x = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
        preferredCameraDevice: selfie ? CameraDevice.front : CameraDevice.rear,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      setState(() {
        if (selfie) {
          _selfie = x;
          _selfieBytes = bytes;
        } else {
          _foto = x;
          _fotoBytes = bytes;
        }
      });
    } catch (_) {
      if (mounted) showMsg(context, 'Kamera atau galeri tidak bisa dibuka. Cek izin aplikasi.');
    }
  }

  String _contentType(XFile x) {
    final n = x.name.toLowerCase();
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Future<void> _send() async {
    final foto = _foto;
    final bytes = _fotoBytes;
    if (foto == null || bytes == null) return;
    final api = SessionScope.read(context).api;
    setState(() => _busy = true);
    try {
      final ct = _contentType(foto);
      final up = await api.uploadUrls(contentType: ct, withSelfie: _selfieBytes != null);
      await api.putToStorage(up.putUrlFoto, bytes, ct);
      String? selfieKey;
      if (_selfieBytes != null && up.putUrlSelfie != null && up.selfieKey != null) {
        await api.putToStorage(up.putUrlSelfie!, _selfieBytes!, _contentType(_selfie!));
        selfieKey = up.selfieKey;
      }
      await api.createKabar(
        fotoKey: up.fotoKey,
        selfieKey: selfieKey,
        caption: _caption.text.trim(),
        mood: _mood,
        promptId: widget.prompt?.id,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        showError(context, e);
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
            child: Row(children: [
              TextButton(onPressed: _busy ? null : () => Navigator.pop(context, false), child: Text('Batal', style: inter(15, w: FontWeight.w600, color: C.sub))),
              Expanded(child: Center(child: Text('Kirim kabar', style: fredoka(20)))),
              const SizedBox(width: 64),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (widget.prompt != null)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(color: const Color(0xFFFBF0C9), borderRadius: BorderRadius.circular(16)),
                    child: Text(widget.prompt!.teks, style: inter(13, w: FontWeight.w600, color: const Color(0xFF8A5A12))),
                  ),
                AspectRatio(
                  aspectRatio: 4 / 4.2,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(fit: StackFit.expand, children: [
                      if (_fotoBytes != null)
                        Image.memory(_fotoBytes!, fit: BoxFit.cover)
                      else
                        Container(
                          color: C.ink,
                          alignment: Alignment.center,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.photo_camera_outlined, color: Color(0xFFCFC6EE), size: 44),
                            const SizedBox(height: 8),
                            Text('Ambil foto buat ${s.partnerName}', style: inter(13, color: const Color(0xFFCFC6EE))),
                          ]),
                        ),
                      Positioned(
                        left: 12,
                        top: 12,
                        child: Container(
                          width: 72,
                          height: 96,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white, width: 2.5),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(11.5),
                            child: _selfieBytes != null
                                ? Image.memory(_selfieBytes!, fit: BoxFit.cover)
                                : Center(child: Text('Selfie', style: inter(11, color: Colors.white))),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 12,
                        top: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(999)),
                          child: Text('${clockWib()} WIB', style: inter(12, w: FontWeight.w600, color: Colors.white)),
                        ),
                      ),
                      Positioned(
                        right: 10,
                        bottom: 4,
                        child: PetView(species: s.species, skin: s.pet?.outfit.skin ?? 'asli', size: 64),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 14),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  _round(Icons.photo_library_outlined, 'Pilih dari galeri', () => _pick(source: ImageSource.gallery, selfie: false)),
                  Semantics(
                    button: true,
                    label: 'Ambil foto',
                    child: GestureDetector(
                      onTap: _busy ? null : () => _pick(source: ImageSource.camera, selfie: false),
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.primary, width: 4)),
                        padding: const EdgeInsets.all(5),
                        child: Container(decoration: const BoxDecoration(color: C.primary, shape: BoxShape.circle)),
                      ),
                    ),
                  ),
                  _round(Icons.face_retouching_natural_rounded, _selfie == null ? 'Ambil selfie' : 'Ganti selfie', () => _pick(source: ImageSource.camera, selfie: true)),
                ]),
                const SizedBox(height: 16),
                Text('Ceritain sedikit', style: inter(13, w: FontWeight.w600)),
                const SizedBox(height: 6),
                TextField(
                  controller: _caption,
                  maxLines: 2,
                  maxLength: 280,
                  decoration: InputDecoration(
                    hintText: 'Lagi ngapain? Lihat apa?',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.all(14),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.lav, width: 1.5)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.primary, width: 1.5)),
                  ),
                ),
                const SizedBox(height: 10),
                Text('Perasaanmu', style: inter(13, w: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final m in _moods)
                    GestureDetector(
                      onTap: () => setState(() => _mood = _mood == m ? null : m),
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _mood == m ? C.primary : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: _mood == m ? C.primary : C.lav, width: 1.5),
                        ),
                        child: Text(kapital(m), style: inter(13, w: FontWeight.w600, color: _mood == m ? Colors.white : C.ink)),
                      ),
                    ),
                ]),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: PrimaryButton(
              label: _foto == null ? 'Ambil foto dulu' : 'Kirim ke ${s.partnerName}',
              loading: _busy,
              onPressed: _foto == null ? null : _send,
              icon: _foto == null ? null : const Icon(Icons.send_rounded, size: 18),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _round(IconData icon, String label, VoidCallback f) => Semantics(
        button: true,
        label: label,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: _busy ? null : f,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: C.lav, width: 1.5)),
              child: Icon(icon, color: C.ink, size: 24),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: inter(11, color: C.muted)),
        ]),
      );
}
