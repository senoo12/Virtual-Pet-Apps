import 'dart:async';

import 'package:flutter/material.dart';

import '../art/art.dart';
import '../core/models.dart';
import '../core/util.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _rooms = [
  ('Lavender', '#E6E0F7'),
  ('Mint', '#D6F0E8'),
  ('Langit', '#DCEBFA'),
  ('Lemon', '#FBF0C9'),
  ('Sakura', '#FBE0E8'),
];

const _tabs = [('head', 'Kepala'), ('face', 'Wajah'), ('neck', 'Leher'), ('body', 'Baju'), ('feet', 'Sepatu')];

enum _Mode { buy, wear, remove }

class _Pending {
  final String kind; // item | skin | room
  final String slot;
  final String id; // item id, atau hex untuk room
  final String name;
  final _Mode mode;
  final int cost;
  const _Pending(this.kind, this.slot, this.id, this.name, this.mode, this.cost);
}

class LemariScreen extends StatefulWidget {
  const LemariScreen({super.key, required this.active});
  final bool active;
  @override
  State<LemariScreen> createState() => _LemariScreenState();
}

class _LemariScreenState extends State<LemariScreen> {
  ItemsResponse? _data;
  String? _error;
  String _tab = 'head';
  bool _skinMode = true;
  _Pending? _pending;
  bool _saving = false;
  StreamSubscription<RealtimeEvent>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sub = SessionScope.read(context).events.listen((e) {
        if (e.type == 'wardrobe.updated') _load();
      });
      _load();
    });
  }

  @override
  void didUpdateWidget(covariant LemariScreen old) {
    super.didUpdateWidget(old);
    if (!old.active && widget.active) _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await SessionScope.read(context).api.items();
      if (mounted) {
        setState(() {
          _data = r;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted && _data == null) setState(() => _error = errorText(e));
    }
  }

  void _ask(_Pending p) {
    setState(() => _pending = p);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ConfirmSheet(
        pending: p,
        koin: _data?.koin ?? 0,
        species: SessionScope.read(context).species,
        onCancel: () => Navigator.pop(ctx),
        onConfirm: () async {
          Navigator.pop(ctx);
          await _apply(p);
        },
      ),
    ).whenComplete(() {
      if (mounted) setState(() => _pending = null);
    });
  }

  Future<void> _apply(_Pending p) async {
    final s = SessionScope.read(context);
    setState(() => _saving = true);
    try {
      if (p.kind == 'room') {
        await s.api.setRoomColor(p.id);
      } else {
        if (p.mode == _Mode.buy) await s.api.buyItem(p.id);
        final slot = p.slot;
        final itemId = p.mode == _Mode.remove || (slot == 'skin' && p.id == 'asli') ? null : p.id;
        await s.api.wear(slot, itemId);
      }
      await _load();
      await s.refreshPet();
    } catch (e) {
      if (mounted) showError(context, e);
      await _load();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    final d = _data;
    if (d == null) {
      return SafeArea(
        child: _error != null
            ? ErrorRetry(message: _error!, onRetry: _load)
            : const Center(child: CircularProgressIndicator(color: C.primary)),
      );
    }
    final worn = d.outfit;
    // pratinjau: yang sedang dikonfirmasi langsung dicoba di pet
    var room = worn.roomColor;
    var skin = worn.skin;
    var head = worn.head, face = worn.face, neck = worn.neck, body = worn.body, feet = worn.feet;
    final p = _pending;
    if (p != null) {
      final remove = p.mode == _Mode.remove;
      switch (p.kind) {
        case 'room':
          room = p.id;
          break;
        case 'skin':
          skin = p.id;
          break;
        default:
          final v = remove ? null : p.id;
          switch (p.slot) {
            case 'head':
              head = v;
              break;
            case 'face':
              face = v;
              break;
            case 'neck':
              neck = v;
              break;
            case 'body':
              body = v;
              break;
            case 'feet':
              feet = v;
              break;
          }
      }
    }
    final view = Outfit(head: head, face: face, neck: neck, body: body, feet: feet, skin: skin, roomColor: room);
    final skins = d.items.where((i) => i.slot == 'skin').toList();
    final items = d.items.where((i) => i.slot == _tab).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Dandani ${s.petName}', style: inter(13, color: C.muted)),
                Text('Lemari', style: fredoka(30, w: FontWeight.w700)),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 18, height: 18, decoration: const BoxDecoration(color: C.gold, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text('${d.koin}', style: fredoka(17)),
                const SizedBox(width: 4),
                Text('koin berdua', style: inter(11, color: C.muted)),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: 236,
            decoration: BoxDecoration(color: hexColor(room), borderRadius: BorderRadius.circular(28)),
            alignment: Alignment.bottomCenter,
            padding: const EdgeInsets.only(bottom: 18),
            child: DressedPet(species: s.species, outfit: view, size: 190),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: Text(_skinMode ? 'Skin bulu' : 'Warna latar', style: fredoka(18))),
            _segment(),
          ]),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              if (_skinMode)
                for (final it in skins) _skinSwatch(it, worn.skin, s.species)
              else
                for (final r in _rooms) _roomSwatch(r.$1, r.$2, worn.roomColor),
            ]),
          ),
          const SizedBox(height: 6),
          Text(
            _skinMode ? 'Skin dibeli pakai koin berdua. Yang terkunci terbuka di level tertentu.' : 'Latar kamar berubah untuk kalian berdua, gratis.',
            style: inter(12, color: C.muted),
          ),
          const SizedBox(height: 16),
          Text('Aksesori', style: fredoka(18)),
          const SizedBox(height: 10),
          Row(children: [
            for (final t in _tabs)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = t.$1),
                    child: Container(
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: _tab == t.$1 ? C.ink : Colors.white, borderRadius: BorderRadius.circular(999)),
                      child: Text(t.$2, style: inter(12, w: FontWeight.w600, color: _tab == t.$1 ? Colors.white : C.ink)),
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.72,
            children: [for (final it in items) _itemCard(it)],
          ),
          if (_saving)
            const Padding(padding: EdgeInsets.only(top: 12), child: Center(child: CircularProgressIndicator(color: C.primary))),
        ],
      ),
    );
  }

  Widget _segment() {
    Widget seg(String label, bool on, VoidCallback f) => GestureDetector(
          onTap: f,
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: on ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(10)),
            child: Text(label, style: inter(13, w: FontWeight.w600, color: on ? C.ink : C.sub)),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: C.lav, borderRadius: BorderRadius.circular(13)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg('Skin', _skinMode, () => setState(() => _skinMode = true)),
        seg('Latar', !_skinMode, () => setState(() => _skinMode = false)),
      ]),
    );
  }

  Widget _swatchShell({required bool on, required Widget child, required String label, required VoidCallback? onTap}) => Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Semantics(
          button: true,
          selected: on,
          label: label,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: on ? C.ink : Colors.white, width: 3), boxShadow: const [BoxShadow(color: Color(0xFFCFC6EE), spreadRadius: 1)]),
              child: child,
            ),
          ),
        ),
      );

  Widget _skinSwatch(Item it, String current, String species) {
    final cols = skinSwatch(it.id, species: species);
    final on = it.id == current || (skinKey(it.id) == skinKey(current));
    final locked = it.locked && !it.owned;
    final label = locked
        ? '${it.nama}, terkunci level ${it.minLevel}'
        : it.owned
            ? '${it.nama}, dimiliki'
            : '${it.nama}, ${it.harga} koin';
    return _swatchShell(
      on: on,
      label: label,
      onTap: locked || on
          ? null
          : () => _ask(_Pending('skin', 'skin', it.id, it.nama, it.owned ? _Mode.wear : _Mode.buy, it.owned ? 0 : it.harga)),
      child: ClipOval(
        child: SizedBox(
          width: 38,
          height: 38,
          child: Stack(children: [
            Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, stops: const [0.5, 0.5], colors: [cols[1], cols[0]])))),
            if (locked) const Center(child: Icon(Icons.lock_rounded, size: 16, color: Colors.white)),
          ]),
        ),
      ),
    );
  }

  Widget _roomSwatch(String name, String hex, String current) {
    final on = hex.toUpperCase() == current.toUpperCase();
    return _swatchShell(
      on: on,
      label: name,
      onTap: on ? null : () => _ask(_Pending('room', 'room', hex, name, _Mode.wear, 0)),
      child: Container(width: 38, height: 38, decoration: BoxDecoration(color: hexColor(hex), shape: BoxShape.circle)),
    );
  }

  Widget _itemCard(Item it) {
    final locked = it.locked && !it.owned;
    final note = it.worn
        ? 'Dipakai'
        : locked
            ? 'Lvl ${it.minLevel}'
            : it.owned
                ? 'Punya'
                : '${it.harga} koin';
    final noteColor = it.worn ? C.primary : (locked ? const Color(0xFF8A5A12) : C.muted);
    return Semantics(
      button: true,
      label: '${it.nama}, $note',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: locked
            ? null
            : () => _ask(_Pending('item', it.slot, it.id, it.nama, it.worn ? _Mode.remove : (it.owned ? _Mode.wear : _Mode.buy), it.owned ? 0 : it.harga)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(2, 8, 2, 6),
          decoration: BoxDecoration(
            color: locked ? C.track : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: it.worn ? C.primary : Colors.transparent, width: 2),
          ),
          child: Column(children: [
            FittedBox(fit: BoxFit.scaleDown, child: AccessoryView(itemId: it.id, thumb: true)),
            const SizedBox(height: 4),
            Text(it.nama, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: inter(11, w: FontWeight.w600, height: 1.2)),
            const Spacer(),
            Text(note, style: inter(10, color: noteColor, w: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({required this.pending, required this.koin, required this.species, required this.onCancel, required this.onConfirm});
  final _Pending pending;
  final int koin;
  final String species;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final p = pending;
    final left = koin - p.cost;
    final enough = left >= 0;
    final title = switch (p.mode) {
      _Mode.buy => 'Beli ${p.name}?',
      _Mode.wear => p.kind == 'room' ? 'Ganti latar ke ${p.name}?' : 'Pakai ${p.name}?',
      _Mode.remove => 'Lepas ${p.name}?',
    };
    final body = switch (p.mode) {
      _Mode.buy => 'Dibeli pakai koin berdua, jadi koin pasanganmu juga ikut berkurang. Lihat dulu pratinjaunya di atas.',
      _Mode.wear => p.kind == 'room' ? 'Latar kamar berubah untuk kalian berdua.' : 'Sudah dimiliki, gak pakai koin. Pratinjaunya kelihatan di atas.',
      _Mode.remove => 'Item tetap tersimpan di lemari dan bisa dipakai lagi kapan aja.',
    };
    final btn = p.mode == _Mode.buy
        ? (enough ? 'Beli ${p.cost} koin' : 'Koin kurang')
        : (p.mode == _Mode.remove ? 'Lepas' : (p.kind == 'room' ? 'Ganti' : 'Pakai'));
    final btnColor = p.mode == _Mode.buy && !enough ? const Color(0xFF8A82A6) : (p.mode == _Mode.remove ? C.danger : C.primary);

    Widget thumb;
    if (p.kind == 'room') {
      thumb = Container(width: 64, height: 64, decoration: BoxDecoration(color: hexColor(p.id), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white, width: 3), boxShadow: const [BoxShadow(color: Color(0xFFCFC6EE), spreadRadius: 1)]));
    } else if (p.kind == 'skin') {
      final cols = skinSwatch(p.id, species: species);
      thumb = Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, stops: const [0.5, 0.5], colors: [cols[1], cols[0]]),
        ),
      );
    } else {
      thumb = Container(width: 64, height: 64, decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(18)), alignment: Alignment.center, child: FittedBox(child: AccessoryView(itemId: p.id, thumb: true)));
    }

    return Container(
      padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + MediaQuery.of(context).padding.bottom),
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: C.lavDeep, borderRadius: BorderRadius.circular(999)))),
        const SizedBox(height: 14),
        Row(children: [
          thumb,
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: fredoka(19)),
              const SizedBox(height: 4),
              Text(body, style: inter(13, color: C.sub, height: 1.4)),
            ]),
          ),
        ]),
        if (p.mode == _Mode.buy) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              _line('Koin berdua sekarang', '$koin', C.ink),
              const SizedBox(height: 6),
              _line('Harga', '−${p.cost}', C.ink),
              const Divider(height: 18, color: C.lav),
              _line('Sisa koin', enough ? '$left' : 'Kurang ${-left}', enough ? C.ink : C.danger, bold: true),
            ]),
          ),
        ],
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(side: const BorderSide(color: C.lav, width: 1.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: Text('Batal', style: inter(15, w: FontWeight.w600)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: PrimaryButton(label: btn, color: btnColor, height: 52, onPressed: p.mode == _Mode.buy && !enough ? null : onConfirm),
          ),
        ]),
        const SizedBox(height: 8),
        Text(
          p.mode == _Mode.buy ? (enough ? 'Setelah dibeli, item langsung dipakai.' : 'Kumpulkan koin dengan merawat bareng dan main mini game.') : '',
          style: inter(12, color: C.muted),
        ),
      ]),
    );
  }

  Widget _line(String a, String b, Color c, {bool bold = false}) => Row(children: [
        Expanded(child: Text(a, style: inter(13, color: C.sub))),
        Text(b, style: inter(14, w: bold ? FontWeight.w700 : FontWeight.w600, color: c)),
      ]);
}
