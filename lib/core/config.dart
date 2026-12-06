/// Semua nilai build-time dibaca lewat --dart-define (lihat workflow rilis).
class Config {
  /// URL backend Go, tanpa garis miring di akhir. Bawaan: server produksi. Server lokal dari emulator: http://10.0.2.2:8080.
  static const String apiBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'https://virtual-pet.duckdns.org');

  /// Repo rilis publik "owner/repo" untuk cek update. Kosong = cek update mati.
  static const String updateRepo = String.fromEnvironment('UPDATE_REPO');

  /// Secret kosong di CI menghasilkan nilai kosong, jadi pakai alamat bawaan.
  static String get base {
    final b = apiBaseUrl.isEmpty ? 'https://virtual-pet.duckdns.org' : apiBaseUrl;
    return b.endsWith('/') ? b.substring(0, b.length - 1) : b;
  }

  static String get wsBase => base.startsWith('https')
      ? base.replaceFirst('https', 'wss')
      : base.replaceFirst('http', 'ws');
}
