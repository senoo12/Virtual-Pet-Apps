// Model data, mengikuti skema di openapi.yaml.

double _num(dynamic v, [double d = 0]) => v is num ? v.toDouble() : d;
int _int(dynamic v, [int d = 0]) => v is num ? v.toInt() : d;
String _str(dynamic v, [String d = '']) => v is String ? v : d;
String? _strN(dynamic v) => v is String ? v : null;
Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
DateTime? _date(dynamic v) => v is String ? DateTime.tryParse(v) : null;

class User {
  final String id;
  final String email;
  final String? displayName;
  final String? avatarUrl;
  const User({required this.id, required this.email, this.displayName, this.avatarUrl});
  factory User.fromJson(dynamic j) {
    final m = _map(j);
    return User(
      id: _str(m['id']),
      email: _str(m['email']),
      displayName: _strN(m['display_name']),
      avatarUrl: _strN(m['avatar_url']),
    );
  }

  /// Nama pendek untuk ditampilkan di UI.
  String get shortName {
    final n = (displayName ?? '').trim();
    if (n.isNotEmpty) return n.split(RegExp(r'\s+')).first;
    final local = email.split('@').first;
    return local.isEmpty ? 'Pasangan' : local;
  }

  String get initial => shortName.isEmpty ? '?' : shortName.substring(0, 1).toUpperCase();
}

class TokenPair {
  final String accessToken;
  final String refreshToken;
  final int expiresIn;
  const TokenPair(this.accessToken, this.refreshToken, this.expiresIn);
  factory TokenPair.fromJson(dynamic j) {
    final m = _map(j);
    return TokenPair(_str(m['access_token']), _str(m['refresh_token']), _int(m['expires_in'], 900));
  }
}

class Couple {
  final String id;
  final String inviteCode;
  final String status; // menunggu | aktif
  final User? userA;
  final User? userB;
  final String? kotaA;
  final String? kotaB;
  final double? jarakKm;
  final String? tglKetemuan; // YYYY-MM-DD
  final String pengingat; // pagi | siang | malam
  final int koin;
  final DateTime? codeExpiresAt;
  const Couple({
    required this.id,
    required this.inviteCode,
    required this.status,
    this.userA,
    this.userB,
    this.kotaA,
    this.kotaB,
    this.jarakKm,
    this.tglKetemuan,
    this.pengingat = 'pagi',
    this.koin = 0,
    this.codeExpiresAt,
  });
  factory Couple.fromJson(dynamic j) {
    final m = _map(j);
    return Couple(
      id: _str(m['id']),
      inviteCode: _str(m['invite_code']),
      status: _str(m['status'], 'menunggu'),
      userA: m['user_a'] == null ? null : User.fromJson(m['user_a']),
      userB: m['user_b'] == null ? null : User.fromJson(m['user_b']),
      kotaA: _strN(m['kota_a']),
      kotaB: _strN(m['kota_b']),
      jarakKm: m['jarak_km'] is num ? (m['jarak_km'] as num).toDouble() : null,
      tglKetemuan: _strN(m['tgl_ketemuan']),
      pengingat: _str(m['pengingat'], 'pagi'),
      koin: _int(m['koin']),
      codeExpiresAt: _date(m['code_expires_at']),
    );
  }
}

class Pet {
  final String id;
  final String species;
  final String skin;
  final String noPet;
  final String nama;
  final String? tempatMenetas;
  final String? sifat;
  final String golCamilan;
  final String hobi;
  final double makan, senang, energi, sehat;
  final bool sakit;
  final int xp;
  final int level;
  final DateTime? bornAt;
  final String? ktpUpdatedBy;
  final DateTime? ktpUpdatedAt;
  const Pet({
    required this.id,
    required this.species,
    required this.skin,
    required this.noPet,
    required this.nama,
    this.tempatMenetas,
    this.sifat,
    this.golCamilan = '',
    this.hobi = '',
    required this.makan,
    required this.senang,
    required this.energi,
    required this.sehat,
    required this.sakit,
    required this.xp,
    required this.level,
    this.bornAt,
    this.ktpUpdatedBy,
    this.ktpUpdatedAt,
  });
  factory Pet.fromJson(dynamic j) {
    final m = _map(j);
    return Pet(
      id: _str(m['id']),
      species: _str(m['species'], 'kucing'),
      skin: _str(m['skin'], 'asli'),
      noPet: _str(m['no_pet']),
      nama: _str(m['nama'], 'Mochi'),
      tempatMenetas: _strN(m['tempat_menetas']),
      sifat: _strN(m['sifat']),
      golCamilan: _str(m['gol_camilan']),
      hobi: _str(m['hobi']),
      makan: _num(m['makan']),
      senang: _num(m['senang']),
      energi: _num(m['energi']),
      sehat: _num(m['sehat']),
      sakit: m['sakit'] == true,
      xp: _int(m['xp']),
      level: _int(m['level'], 1),
      bornAt: _date(m['born_at']),
      ktpUpdatedBy: _strN(m['ktp_updated_by']),
      ktpUpdatedAt: _date(m['ktp_updated_at']),
    );
  }
}

class Outfit {
  final String? head, face, neck, body, feet;
  final String skin;
  final String roomColor;
  const Outfit({this.head, this.face, this.neck, this.body, this.feet, this.skin = 'asli', this.roomColor = '#E6E0F7'});
  factory Outfit.fromJson(dynamic j) {
    final m = _map(j);
    return Outfit(
      head: _strN(m['head']),
      face: _strN(m['face']),
      neck: _strN(m['neck']),
      body: _strN(m['body']),
      feet: _strN(m['feet']),
      skin: _str(m['skin'], 'asli'),
      roomColor: _str(m['room_color'], '#E6E0F7'),
    );
  }
  String? slot(String s) {
    switch (s) {
      case 'head':
        return head;
      case 'face':
        return face;
      case 'neck':
        return neck;
      case 'body':
        return body;
      case 'feet':
        return feet;
      case 'skin':
        return skin;
    }
    return null;
  }
}

class SlotRow {
  final bool makan, senang, energi;
  const SlotRow(this.makan, this.senang, this.energi);
  factory SlotRow.fromJson(dynamic j) {
    final m = _map(j);
    return SlotRow(m['makan'] == true, m['senang'] == true, m['energi'] == true);
  }
  bool of(String key) => key == 'makan' ? makan : (key == 'senang' ? senang : energi);
}

class PetState {
  final Pet pet;
  final Outfit outfit;
  final Map<String, SlotRow> slots; // pagi, siang, malam
  final String phase;
  final String careDay;
  final int koin;
  const PetState({required this.pet, required this.outfit, required this.slots, required this.phase, required this.careDay, required this.koin});
  factory PetState.fromJson(dynamic j) {
    final m = _map(j);
    final s = _map(m['slots_today']);
    return PetState(
      pet: Pet.fromJson(m['pet']),
      outfit: Outfit.fromJson(m['outfit']),
      slots: {for (final p in const ['pagi', 'siang', 'malam']) p: SlotRow.fromJson(s[p])},
      phase: _str(m['phase'], 'pagi'),
      careDay: _str(m['care_day']),
      koin: _int(m['koin']),
    );
  }
}

class CareResult {
  final PetState state;
  final double kmMaju;
  final int koinDidapat;
  final String? posNama;
  final String? posHadiah;
  const CareResult(this.state, this.kmMaju, this.koinDidapat, this.posNama, this.posHadiah);
  factory CareResult.fromJson(dynamic j) {
    final m = _map(j);
    final pos = m['pos_tercapai'];
    return CareResult(
      PetState.fromJson(m),
      _num(m['km_maju']),
      _int(m['koin_didapat']),
      pos is Map ? _strN(pos['nama']) : null,
      pos is Map ? _strN(pos['hadiah_item']) : null,
    );
  }
}

class MeResponse {
  final User user;
  final Couple? couple;
  final String? role; // a | b
  final Pet? pet;
  final String? nextScreen;
  const MeResponse({required this.user, this.couple, this.role, this.pet, this.nextScreen});
  factory MeResponse.fromJson(dynamic j) {
    final m = _map(j);
    return MeResponse(
      user: User.fromJson(m['user']),
      couple: m['couple'] == null ? null : Couple.fromJson(m['couple']),
      role: _strN(m['role']),
      pet: m['pet'] == null ? null : Pet.fromJson(m['pet']),
      nextScreen: _strN(m['next_screen']),
    );
  }

  /// Layar awal. Dipakai `next_screen` dari server; kalau kosong, dihitung sendiri.
  String get screen {
    final n = nextScreen;
    if (n != null && n.isNotEmpty) return n;
    final c = couple;
    if (c == null) return 'sambungkan';
    if (c.status != 'aktif') return 'menunggu_pasangan';
    if (pet == null) return role == 'a' ? 'pilih_hewan' : 'tunggu_pembuat_kode';
    return 'beranda';
  }

  User? get partner {
    final c = couple;
    if (c == null) return null;
    return role == 'a' ? c.userB : c.userA;
  }
}

class Item {
  final String id, slot, nama;
  final int harga, minLevel;
  final bool gratis, owned, worn, locked;
  const Item({
    required this.id,
    required this.slot,
    required this.nama,
    required this.harga,
    required this.minLevel,
    required this.gratis,
    this.owned = false,
    this.worn = false,
    this.locked = false,
  });
  factory Item.fromJson(dynamic j) {
    final m = _map(j);
    return Item(
      id: _str(m['id']),
      slot: _str(m['slot']),
      nama: _str(m['nama']),
      harga: _int(m['harga']),
      minLevel: _int(m['min_level'], 1),
      gratis: m['gratis'] == true,
      owned: m['owned'] == true,
      worn: m['worn'] == true,
      locked: m['locked'] == true,
    );
  }
}

class ItemsResponse {
  final int koin, level;
  final Outfit outfit;
  final List<Item> items;
  const ItemsResponse(this.koin, this.level, this.outfit, this.items);
  factory ItemsResponse.fromJson(dynamic j) {
    final m = _map(j);
    return ItemsResponse(
      _int(m['koin']),
      _int(m['level'], 1),
      Outfit.fromJson(m['outfit']),
      (m['items'] is List ? m['items'] as List : const []).map(Item.fromJson).toList(),
    );
  }
}

class StreakDay {
  final String date;
  final bool done;
  const StreakDay(this.date, this.done);
}

class Streak {
  final int current, best, meActions, partnerActions;
  final List<StreakDay> week;
  const Streak(this.current, this.best, this.week, this.meActions, this.partnerActions);
  factory Streak.fromJson(dynamic j) {
    final m = _map(j);
    final today = _map(m['today']);
    return Streak(
      _int(m['current']),
      _int(m['best']),
      (m['week'] is List ? m['week'] as List : const [])
          .map((e) => StreakDay(_str(_map(e)['date']), _map(e)['done'] == true))
          .toList(),
      _int(today['me_actions']),
      _int(today['partner_actions']),
    );
  }
}

class CareLog {
  final int id;
  final String action, phase, careDay;
  final User user;
  final double kmMaju;
  final DateTime? createdAt;
  const CareLog(this.id, this.action, this.phase, this.careDay, this.user, this.kmMaju, this.createdAt);
  factory CareLog.fromJson(dynamic j) {
    final m = _map(j);
    return CareLog(_int(m['id']), _str(m['action']), _str(m['phase']), _str(m['care_day']), User.fromJson(m['user']),
        _num(m['km_maju']), _date(m['created_at']));
  }
}

class CarePage {
  final List<CareLog> items;
  final int? nextBefore;
  const CarePage(this.items, this.nextBefore);
  factory CarePage.fromJson(dynamic j) {
    final m = _map(j);
    return CarePage((m['items'] is List ? m['items'] as List : const []).map(CareLog.fromJson).toList(),
        m['next_before'] is num ? (m['next_before'] as num).toInt() : null);
  }
}

class JourneyStop {
  final int urutan, persen;
  final String nama;
  final String? hadiahItem, kartuPos;
  final DateTime? tercapaiAt;
  const JourneyStop(this.urutan, this.persen, this.nama, this.hadiahItem, this.kartuPos, this.tercapaiAt);
  factory JourneyStop.fromJson(dynamic j) {
    final m = _map(j);
    return JourneyStop(_int(m['urutan']), _int(m['persen']), _str(m['nama']), _strN(m['hadiah_item']),
        _strN(m['kartu_pos']), _date(m['tercapai_at']));
  }
}

class Journey {
  final String? dariKota, keKota;
  final double totalKm, progressKm, kmPerHari;
  final String status, statusJadwal;
  final int hariTersisa;
  final List<JourneyStop> stops;
  const Journey({
    this.dariKota,
    this.keKota,
    required this.totalKm,
    required this.progressKm,
    required this.kmPerHari,
    required this.status,
    required this.statusJadwal,
    required this.hariTersisa,
    required this.stops,
  });
  factory Journey.fromJson(dynamic j) {
    final m = _map(j);
    final jr = _map(m['journey']);
    return Journey(
      dariKota: _strN(jr['dari_kota']),
      keKota: _strN(jr['ke_kota']),
      totalKm: _num(jr['total_km']),
      progressKm: _num(jr['progress_km']),
      kmPerHari: _num(m['km_per_hari']),
      status: _str(jr['status'], 'jalan'),
      statusJadwal: _str(m['status_jadwal'], 'sesuai'),
      hariTersisa: _int(m['hari_tersisa']),
      stops: (m['stops'] is List ? m['stops'] as List : const []).map(JourneyStop.fromJson).toList(),
    );
  }
  double get fraction => totalKm <= 0 ? 0 : (progressKm / totalKm).clamp(0.0, 1.0);
}

class Reaction {
  final String userId, kind;
  const Reaction(this.userId, this.kind);
}

class Kabar {
  final String id;
  final User author;
  final String fotoUrl;
  final String? selfieUrl, caption, mood;
  final int? promptId;
  final DateTime? createdAt;
  final List<Reaction> reactions;
  const Kabar({
    required this.id,
    required this.author,
    required this.fotoUrl,
    this.selfieUrl,
    this.caption,
    this.mood,
    this.promptId,
    this.createdAt,
    this.reactions = const [],
  });
  factory Kabar.fromJson(dynamic j) {
    final m = _map(j);
    return Kabar(
      id: _str(m['id']),
      author: User.fromJson(m['author']),
      fotoUrl: _str(m['foto_url']),
      selfieUrl: _strN(m['selfie_url']),
      caption: _strN(m['caption']),
      mood: _strN(m['mood']),
      promptId: m['prompt_id'] is num ? (m['prompt_id'] as num).toInt() : null,
      createdAt: _date(m['created_at']),
      reactions: (m['reactions'] is List ? m['reactions'] as List : const [])
          .map((e) => Reaction(_str(_map(e)['user_id']), _str(_map(e)['kind'])))
          .toList(),
    );
  }
}

class KabarPage {
  final List<Kabar> items;
  final String? nextBefore;
  const KabarPage(this.items, this.nextBefore);
  factory KabarPage.fromJson(dynamic j) {
    final m = _map(j);
    return KabarPage((m['items'] is List ? m['items'] as List : const []).map(Kabar.fromJson).toList(),
        _strN(m['next_before']));
  }
}

class UploadUrls {
  final String fotoKey, putUrlFoto;
  final String? selfieKey, putUrlSelfie;
  const UploadUrls(this.fotoKey, this.putUrlFoto, this.selfieKey, this.putUrlSelfie);
  factory UploadUrls.fromJson(dynamic j) {
    final m = _map(j);
    return UploadUrls(_str(m['foto_key']), _str(m['put_url_foto']), _strN(m['selfie_key']), _strN(m['put_url_selfie']));
  }
}

class DailyPrompt {
  final int id;
  final String teks;
  final bool meSent, partnerSent;
  const DailyPrompt(this.id, this.teks, this.meSent, this.partnerSent);
  factory DailyPrompt.fromJson(dynamic j) {
    final m = _map(j);
    return DailyPrompt(_int(m['id']), _str(m['teks']), m['me_sent'] == true, m['partner_sent'] == true);
  }
}

class MinigameToday {
  final int skorSaya, skorPasangan, skorTim, target;
  final bool hadiahDiklaim;
  final Item? hadiah;
  const MinigameToday(this.skorSaya, this.skorPasangan, this.skorTim, this.target, this.hadiahDiklaim, this.hadiah);
  factory MinigameToday.fromJson(dynamic j) {
    final m = _map(j);
    return MinigameToday(
      _int(m['skor_saya']),
      _int(m['skor_pasangan']),
      _int(m['skor_tim']),
      _int(m['target'], 40),
      m['hadiah_diklaim'] == true,
      m['hadiah'] == null ? null : Item.fromJson(m['hadiah']),
    );
  }
}

class KtpChange {
  final String kolom;
  final String? lama, baru;
  final User? user;
  final DateTime? changedAt;
  const KtpChange(this.kolom, this.lama, this.baru, this.user, this.changedAt);
  factory KtpChange.fromJson(dynamic j) {
    final m = _map(j);
    return KtpChange(_str(m['kolom']), _strN(m['nilai_lama']), _strN(m['nilai_baru']),
        m['user'] == null ? null : User.fromJson(m['user']), _date(m['changed_at']));
  }
}

class RealtimeEvent {
  final String type;
  final Map<String, dynamic> data;
  final String? by;
  final DateTime? at;
  const RealtimeEvent(this.type, this.data, this.by, this.at);
  factory RealtimeEvent.fromJson(dynamic j) {
    final m = _map(j);
    return RealtimeEvent(_str(m['type']), _map(m['data']), _strN(m['by']), _date(m['at']));
  }
}
