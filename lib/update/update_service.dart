import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config.dart';

class AppUpdate {
  final int build;
  final String versionName;
  final String apkUrl;
  final String? sha256;
  final String notes;
  AppUpdate(this.build, this.versionName, this.apkUrl, this.sha256, this.notes);

  /// Catatan rilis yang diawali `[wajib]` menyembunyikan tombol "Nanti".
  bool get mandatory => notes.trimLeft().toLowerCase().startsWith('[wajib]');

  /// Catatan tanpa penanda `[wajib]`.
  String get cleanNotes {
    final t = notes.trim();
    return t.toLowerCase().startsWith('[wajib]') ? t.substring(7).trim() : t;
  }
}

/// Cek rilis terbaru di GitHub Releases lalu pasang APK-nya dari dalam aplikasi.
class UpdateService {
  static const _prefLastCheck = 'update.lastCheckMs';
  static const _minInterval = Duration(hours: 6);

  /// null = sudah versi terbaru (atau gagal cek, misalnya offline).
  ///
  /// [force] melewati batas sekali per 6 jam (API GitHub tanpa token dibatasi
  /// 60 request per jam per IP). Update wajib tetap muncul walau pengguna
  /// menekan "Nanti" sebelumnya, karena cek berikutnya ikut batas waktu itu.
  static Future<AppUpdate?> check({bool force = false}) async {
    if (Config.updateRepo.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().millisecondsSinceEpoch;
      final last = prefs.getInt(_prefLastCheck) ?? 0;
      if (!force && now - last < _minInterval.inMilliseconds) return null;

      final res = await http
          .get(Uri.parse('https://api.github.com/repos/${Config.updateRepo}/releases/latest'),
              headers: {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 8));
      // Waktu cek dicatat setelah ada jawaban, termasuk 403/404, supaya tidak menghabiskan jatah.
      await prefs.setInt(_prefLastCheck, now);
      if (res.statusCode != 200) return null;
      final rel = jsonDecode(res.body) as Map<String, dynamic>;

      // tag: v1.0.0-build.42  -> build 42
      final tag = rel['tag_name'] as String;
      final m = RegExp(r'^v(.+)-build\.(\d+)$').firstMatch(tag);
      if (m == null) return null;
      final latestBuild = int.parse(m.group(2)!);

      final info = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(info.buildNumber) ?? 0;
      if (latestBuild <= currentBuild) return null;

      final assets = (rel['assets'] as List).cast<Map<String, dynamic>>();
      String? url(String name) {
        for (final a in assets) {
          if (a['name'] == name) return a['browser_download_url'] as String;
        }
        return null;
      }

      final apk = url('mochi.apk');
      if (apk == null) return null;

      String? sha;
      final shaUrl = url('mochi.apk.sha256');
      if (shaUrl != null) {
        final s = await http.get(Uri.parse(shaUrl)).timeout(const Duration(seconds: 8));
        if (s.statusCode == 200) sha = s.body.trim();
      }
      return AppUpdate(latestBuild, m.group(1)!, apk, sha, (rel['body'] ?? '') as String);
    } catch (_) {
      return null;
    }
  }

  /// Unduh lalu buka layar instalasi Android. Stream berisi progres 0-100.
  static Stream<OtaEvent> install(AppUpdate u) => OtaUpdate().execute(
        u.apkUrl,
        destinationFilename: 'mochi-${u.build}.apk',
        sha256checksum: u.sha256,
      );
}
