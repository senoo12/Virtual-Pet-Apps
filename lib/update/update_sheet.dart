import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ota_update/ota_update.dart';

import '../theme.dart';
import '../widgets/common.dart';
import 'update_service.dart';

/// Panggil sekali setelah Beranda tampil.
Future<void> maybeShowUpdate(BuildContext context) async {
  final u = await UpdateService.check();
  if (u == null || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isDismissible: !u.mandatory,
    enableDrag: !u.mandatory,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => UpdateSheet(update: u),
  );
}

class UpdateSheet extends StatefulWidget {
  const UpdateSheet({super.key, required this.update});
  final AppUpdate update;
  @override
  State<UpdateSheet> createState() => _UpdateSheetState();
}

enum _Phase { ask, downloading, installing, failed }

class _UpdateSheetState extends State<UpdateSheet> {
  _Phase _phase = _Phase.ask;
  int _percent = 0;
  String _error = '';
  StreamSubscription<OtaEvent>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      _phase = _Phase.downloading;
      _percent = 0;
    });
    _sub?.cancel();
    _sub = UpdateService.install(widget.update).listen(
      (e) {
        if (!mounted) return;
        switch (e.status) {
          case OtaStatus.DOWNLOADING:
            setState(() {
              _phase = _Phase.downloading;
              _percent = int.tryParse(e.value ?? '') ?? _percent;
            });
            break;
          case OtaStatus.INSTALLING:
            setState(() => _phase = _Phase.installing);
            break;
          case OtaStatus.ALREADY_RUNNING_ERROR:
            break;
          case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
            _fail('Izin "Instal aplikasi tidak dikenal" belum diaktifkan untuk Mochi.');
            break;
          case OtaStatus.CHECKSUM_ERROR:
            _fail('Berkas unduhan rusak (checksum tidak cocok). Coba lagi ya.');
            break;
          case OtaStatus.DOWNLOAD_ERROR:
          case OtaStatus.INTERNAL_ERROR:
          case OtaStatus.CANCELED:
            _fail('Unduhan gagal. Cek internetmu lalu coba lagi.');
            break;
          default:
            // Status lain yang bernama *_ERROR (beda antar versi ota_update) dianggap gagal.
            if (e.status.name.endsWith('ERROR')) {
              _fail('Pemasangan gagal. Coba lagi ya.');
            }
            break;
        }
      },
      onError: (_) => _fail('Unduhan gagal. Cek internetmu lalu coba lagi.'),
    );
  }

  void _fail(String msg) {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.failed;
      _error = msg;
    });
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.update;
    final busy = _phase == _Phase.downloading || _phase == _Phase.installing;
    return PopScope(
      canPop: !u.mandatory && !busy,
      child: Container(
        padding: EdgeInsets.fromLTRB(20, 10, 20, 24 + MediaQuery.of(context).padding.bottom),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: C.lavDeep, borderRadius: BorderRadius.circular(999)))),
          const SizedBox(height: 16),
          Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: C.lav, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.system_update_rounded, color: C.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Mochi punya update!', style: fredoka(20)),
                Text('Versi ${u.versionName} (build ${u.build})', style: inter(13, color: C.muted)),
              ]),
            ),
          ]),
          if (u.cleanNotes.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('Yang baru', style: inter(13, w: FontWeight.w600)),
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 140),
              child: SingleChildScrollView(child: Text(u.cleanNotes, style: inter(14, color: C.sub, height: 1.45))),
            ),
          ],
          const SizedBox(height: 16),
          if (_phase == _Phase.downloading || _phase == _Phase.installing) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: _phase == _Phase.installing ? null : (_percent / 100).clamp(0.0, 1.0),
                minHeight: 10,
                backgroundColor: C.track,
                color: C.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _phase == _Phase.installing ? 'Membuka layar instalasi…' : 'Mengunduh… $_percent%',
              style: inter(13, color: C.sub),
            ),
          ] else ...[
            if (_phase == _Phase.failed) ...[
              Text(_error, style: inter(13, color: C.danger, height: 1.4)),
              const SizedBox(height: 10),
            ],
            PrimaryButton(label: _phase == _Phase.failed ? 'Coba lagi' : 'Update', onPressed: _start, height: 52),
            if (!u.mandatory) GhostButton(label: 'Nanti', onPressed: () => Navigator.of(context).pop()),
          ],
          if (_phase == _Phase.ask)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Android akan meminta kamu menekan Instal satu kali. Data login dan peliharaanmu tetap aman.',
                style: inter(12, color: C.muted, height: 1.4),
              ),
            ),
        ]),
      ),
    );
  }
}
