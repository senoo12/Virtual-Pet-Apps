import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'models.dart';
import 'realtime.dart';

enum AuthStatus { loading, signedOut, signedIn }

/// Status global aplikasi: login, data pasangan, dan status pet terbaru.
/// Klien hanya mengirim aksi; angka pet selalu datang dari server.
class Session extends ChangeNotifier {
  Session() {
    api = ApiClient(tokens)..onSessionExpired = _expired;
    _rt = RealtimeClient(api);
    _rt.events.listen(_onEvent);
  }

  final TokenStore tokens = TokenStore();
  late final ApiClient api;
  late final RealtimeClient _rt;
  final StreamController<RealtimeEvent> _events = StreamController<RealtimeEvent>.broadcast();

  AuthStatus status = AuthStatus.loading;
  MeResponse? me;
  PetState? pet;

  /// Semua event realtime (setelah ditangani Session) untuk layar yang butuh.
  Stream<RealtimeEvent> get events => _events.stream;

  // ---------------------------------------------------------------- helper UI
  String get petName => pet?.pet.nama ?? me?.pet?.nama ?? 'Mochi';
  String get species => pet?.pet.species ?? me?.pet?.species ?? 'kucing';
  String get myId => me?.user.id ?? '';
  String get partnerName => me?.partner?.shortName ?? 'Pasangan';
  String get partnerInitial => me?.partner?.initial ?? 'P';
  String get myInitial => me?.user.initial ?? 'K';
  String get screen => me?.screen ?? 'sambungkan';
  bool get isCreator => me?.role == 'a';
  String? get myCity => isCreator ? me?.couple?.kotaA : me?.couple?.kotaB;
  String? get partnerCity => isCreator ? me?.couple?.kotaB : me?.couple?.kotaA;

  // -------------------------------------------------------------------- boot
  Future<void> boot() async {
    await tokens.load();
    if (!tokens.hasSession) {
      status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }
    try {
      await _loadAll();
      status = AuthStatus.signedIn;
    } on ApiException catch (e) {
      // Jaringan mati: tetap masuk kalau sudah punya sesi, data dimuat ulang nanti.
      status = e.isNetwork ? AuthStatus.signedIn : AuthStatus.signedOut;
    }
    notifyListeners();
  }

  Future<void> _loadAll() async {
    me = await api.getMe();
    if (me!.screen == 'beranda') {
      try {
        pet = await api.getPet();
      } on ApiException catch (e) {
        if (e.code != 'NO_PET') rethrow;
      }
    }
    _syncRealtime();
  }

  void _syncRealtime() {
    if (me?.couple != null) {
      _rt.start();
    } else {
      _rt.stop();
    }
  }

  // ------------------------------------------------------------------- login
  /// Email + password. Kalau email belum terdaftar, akun dibuat otomatis.
  Future<void> signIn(String email, String password, {String? displayName}) async {
    await api.login(email, password, displayName: displayName);
    await _loadAll();
    status = AuthStatus.signedIn;
    notifyListeners();
  }

  Future<void> signOut() async {
    _rt.stop();
    await api.logout();
    me = null;
    pet = null;
    status = AuthStatus.signedOut;
    notifyListeners();
  }

  void _expired() {
    _rt.stop();
    me = null;
    pet = null;
    status = AuthStatus.signedOut;
    notifyListeners();
  }

  // ----------------------------------------------------------------- refresh
  Future<void> refreshMe() async {
    try {
      me = await api.getMe();
      if (me!.screen == 'beranda' && pet == null) pet = await api.getPet();
      _syncRealtime();
      notifyListeners();
    } on ApiException catch (_) {}
  }

  Future<void> refreshPet() async {
    try {
      pet = await api.getPet();
      notifyListeners();
    } on ApiException catch (_) {}
  }

  void setPet(PetState s) {
    pet = s;
    notifyListeners();
  }

  /// Dipakai setelah pembuat kode menetaskan pet.
  Future<void> onHatched(PetState s) async {
    pet = s;
    await refreshMe();
    notifyListeners();
  }

  // ---------------------------------------------------------------- realtime
  void _onEvent(RealtimeEvent e) {
    switch (e.type) {
      case 'couple.joined':
        refreshMe();
        break;
      case 'pet.updated':
        try {
          pet = PetState.fromJson(e.data);
          notifyListeners();
        } catch (_) {
          refreshPet();
        }
        break;
      case 'wardrobe.updated':
      case 'pet.ktp_updated':
        refreshPet();
        break;
    }
    if (!_events.isClosed) _events.add(e);
  }

  @override
  void dispose() {
    _rt.stop();
    _events.close();
    super.dispose();
  }
}
