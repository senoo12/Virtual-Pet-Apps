import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'models.dart';

/// Error dari server: `{ "error": { "code", "message", "fields"? } }`.
class ApiException implements Exception {
  final int status;
  final String code;
  final String message;
  final Map<String, String> fields;
  const ApiException(this.status, this.code, this.message, [this.fields = const {}]);

  bool get isNetwork => status == 0;

  @override
  String toString() => message;
}

/// Menyimpan token di Keystore Android lewat flutter_secure_storage.
class TokenStore {
  static const _kAccess = 'mochi.access';
  static const _kRefresh = 'mochi.refresh';
  final FlutterSecureStorage _s = const FlutterSecureStorage();
  String? access;
  String? refresh;

  Future<void> load() async {
    try {
      access = await _s.read(key: _kAccess);
      refresh = await _s.read(key: _kRefresh);
    } catch (_) {
      access = null;
      refresh = null;
    }
  }

  Future<void> save(TokenPair t) async {
    access = t.accessToken;
    refresh = t.refreshToken;
    await _s.write(key: _kAccess, value: access);
    await _s.write(key: _kRefresh, value: refresh);
  }

  Future<void> clear() async {
    access = null;
    refresh = null;
    try {
      await _s.delete(key: _kAccess);
      await _s.delete(key: _kRefresh);
    } catch (_) {}
  }

  bool get hasSession => (refresh ?? '').isNotEmpty;
}

class ApiClient {
  ApiClient(this.tokens);

  final TokenStore tokens;
  final http.Client _http = http.Client();
  Future<bool>? _refreshing;

  /// Dipanggil saat refresh token ditolak (sesi habis).
  void Function()? onSessionExpired;

  static const _timeout = Duration(seconds: 20);

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final q = <String, String>{};
    query?.forEach((k, v) {
      if (v != null) q[k] = '$v';
    });
    return Uri.parse('${Config.base}$path').replace(queryParameters: q.isEmpty ? null : q);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    bool auth = true,
    bool canRetry = true,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (auth && tokens.access != null) headers['Authorization'] = 'Bearer ${tokens.access}';

    http.Response res;
    try {
      final req = http.Request(method, _uri(path, query))..headers.addAll(headers);
      if (body != null) req.body = jsonEncode(body);
      res = await http.Response.fromStream(await _http.send(req).timeout(_timeout));
    } on TimeoutException {
      throw const ApiException(0, 'NETWORK', 'Server lama membalas. Coba lagi ya.');
    } catch (_) {
      throw const ApiException(0, 'NETWORK', 'Tidak bisa terhubung ke server. Cek internetmu.');
    }

    if (res.statusCode == 401 && auth && canRetry && tokens.hasSession) {
      if (await _refreshOnce()) {
        return _send(method, path, body: body, query: query, auth: auth, canRetry: false);
      }
    }
    if (res.statusCode == 204 || res.bodyBytes.isEmpty) {
      if (res.statusCode >= 400) throw ApiException(res.statusCode, 'INTERNAL', 'Terjadi kesalahan di server');
      return null;
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      if (res.statusCode >= 400) throw ApiException(res.statusCode, 'INTERNAL', 'Terjadi kesalahan di server');
      return null;
    }
    if (res.statusCode >= 400) {
      final e = decoded is Map ? decoded['error'] : null;
      if (e is Map) {
        final f = e['fields'] is Map
            ? (e['fields'] as Map).map((k, v) => MapEntry('$k', '$v'))
            : <String, String>{};
        throw ApiException(res.statusCode, '${e['code'] ?? 'INTERNAL'}', '${e['message'] ?? 'Terjadi kesalahan'}', f);
      }
      throw ApiException(res.statusCode, 'INTERNAL', 'Terjadi kesalahan di server');
    }
    return decoded;
  }

  Future<bool> _refreshOnce() => _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<bool> _doRefresh() async {
    try {
      final j = await _send('POST', '/v1/auth/refresh',
          body: {'refresh_token': tokens.refresh}, auth: false, canRetry: false);
      await tokens.save(TokenPair.fromJson(j));
      return true;
    } on ApiException catch (e) {
      // Hanya anggap sesi habis kalau server menolak; gangguan jaringan jangan memaksa keluar.
      if (!e.isNetwork) {
        await tokens.clear();
        onSessionExpired?.call();
      }
      return false;
    }
  }

  /// Token akses yang masih berlaku (untuk WebSocket). null kalau sesi habis.
  Future<String?> validAccessToken() async {
    final t = tokens.access;
    if (t != null && _secondsLeft(t) > 60) return t;
    if (!tokens.hasSession) return null;
    return await _refreshOnce() ? tokens.access : null;
  }

  int _secondsLeft(String jwt) {
    try {
      final parts = jwt.split('.');
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final exp = (jsonDecode(payload) as Map)['exp'];
      return (exp as num).toInt() - DateTime.now().millisecondsSinceEpoch ~/ 1000;
    } catch (_) {
      return 0;
    }
  }

  // ---------------------------------------------------------------- auth
  /// Login email + password. Akun dibuat otomatis pada login pertama.
  /// (Path tetap `/v1/auth/google` demi kompatibilitas klien, sesuai openapi.yaml.)
  Future<(TokenPair, User)> login(String email, String password, {String? displayName}) async {
    final j = await _send('POST', '/v1/auth/google',
        body: {
          'email': email,
          'password': password,
          if (displayName != null && displayName.isNotEmpty) 'display_name': displayName,
        },
        auth: false);
    final pair = TokenPair.fromJson(j);
    await tokens.save(pair);
    return (pair, User.fromJson((j as Map)['user']));
  }

  Future<void> logout() async {
    final r = tokens.refresh;
    if (r != null) {
      try {
        await _send('POST', '/v1/auth/logout', body: {'refresh_token': r}, auth: false, canRetry: false);
      } catch (_) {}
    }
    await tokens.clear();
  }

  Future<MeResponse> getMe() async => MeResponse.fromJson(await _send('GET', '/v1/me'));

  // ------------------------------------------------------------- pasangan
  Future<Couple> createCouple() async => Couple.fromJson(await _send('POST', '/v1/couples'));

  Future<Couple> joinCouple(String code) async =>
      Couple.fromJson(await _send('POST', '/v1/couples/join', body: {'code': code}));

  Future<PetState> hatchPet({
    required String species,
    required String nama,
    required String kotaA,
    required String kotaB,
    required double jarakKm,
    required String tglKetemuan,
    required String pengingat,
  }) async =>
      PetState.fromJson(await _send('POST', '/v1/pets', body: {
        'species': species,
        'nama': nama,
        'kota_a': kotaA,
        'kota_b': kotaB,
        'jarak_km': jarakKm,
        'tgl_ketemuan': tglKetemuan,
        'pengingat': pengingat,
      }));

  // ------------------------------------------------------------------ pet
  Future<PetState> getPet() async => PetState.fromJson(await _send('GET', '/v1/pet'));

  Future<CareResult> care(String action) async =>
      CareResult.fromJson(await _send('POST', '/v1/pet/care', body: {'action': action}));

  Future<PetState> giveMedicine() async => PetState.fromJson(await _send('POST', '/v1/pet/medicine'));

  Future<Pet> updateKtp(Map<String, String> fields) async =>
      Pet.fromJson(await _send('PATCH', '/v1/pet/ktp', body: fields));

  Future<List<KtpChange>> ktpHistory() async {
    final j = await _send('GET', '/v1/pet/ktp/history');
    return ((j as Map)['items'] as List? ?? const []).map(KtpChange.fromJson).toList();
  }

  Future<CarePage> activity({int limit = 20, int? before}) async =>
      CarePage.fromJson(await _send('GET', '/v1/activity', query: {'limit': limit, 'before': before}));

  Future<Streak> streak() async => Streak.fromJson(await _send('GET', '/v1/streak'));

  // --------------------------------------------------------------- lemari
  Future<ItemsResponse> items() async => ItemsResponse.fromJson(await _send('GET', '/v1/items'));

  Future<void> buyItem(String id) async => _send('POST', '/v1/items/$id/buy');

  Future<Outfit> wear(String slot, String? itemId) async =>
      Outfit.fromJson(await _send('PUT', '/v1/outfit', body: {'slot': slot, 'item_id': itemId}));

  Future<Outfit> setRoomColor(String hex) async =>
      Outfit.fromJson(await _send('PUT', '/v1/outfit/room', body: {'room_color': hex}));

  // ------------------------------------------------------------ perjalanan
  Future<Journey> journey() async => Journey.fromJson(await _send('GET', '/v1/journey'));

  // ---------------------------------------------------------------- kabar
  Future<UploadUrls> uploadUrls({required String contentType, required bool withSelfie}) async =>
      UploadUrls.fromJson(await _send('POST', '/v1/kabar/upload-url',
          body: {'content_type': contentType, 'with_selfie': withSelfie}));

  /// Unggah langsung ke R2 lewat presigned URL (tanpa header Authorization).
  Future<void> putToStorage(String url, Uint8List bytes, String contentType) async {
    try {
      final res = await _http
          .put(Uri.parse(url), headers: {'Content-Type': contentType}, body: bytes)
          .timeout(const Duration(seconds: 60));
      if (res.statusCode >= 300) {
        throw const ApiException(0, 'UPLOAD', 'Unggah foto gagal. Coba lagi ya.');
      }
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(0, 'NETWORK', 'Unggah foto gagal. Cek internetmu.');
    }
  }

  Future<KabarPage> listKabar({int limit = 20, String? before}) async =>
      KabarPage.fromJson(await _send('GET', '/v1/kabar', query: {'limit': limit, 'before': before}));

  Future<Kabar> createKabar({
    required String fotoKey,
    String? selfieKey,
    String? caption,
    String? mood,
    int? promptId,
  }) async =>
      Kabar.fromJson(await _send('POST', '/v1/kabar', body: {
        'foto_key': fotoKey,
        if (selfieKey != null) 'selfie_key': selfieKey,
        if (caption != null && caption.isNotEmpty) 'caption': caption,
        if (mood != null) 'mood': mood,
        if (promptId != null) 'prompt_id': promptId,
      }));

  Future<void> deleteKabar(String id) async => _send('DELETE', '/v1/kabar/$id');

  Future<void> addReaction(String id, String kind) async => _send('PUT', '/v1/kabar/$id/reactions/$kind');

  Future<void> removeReaction(String id, String kind) async => _send('DELETE', '/v1/kabar/$id/reactions/$kind');

  Future<DailyPrompt> promptToday() async => DailyPrompt.fromJson(await _send('GET', '/v1/prompt/today'));

  // ------------------------------------------------------------ mini game
  Future<MinigameToday> submitScore(int score) async =>
      MinigameToday.fromJson(await _send('POST', '/v1/minigame/scores', body: {'score': score}));

  Future<MinigameToday> minigameToday() async => MinigameToday.fromJson(await _send('GET', '/v1/minigame/today'));
}
