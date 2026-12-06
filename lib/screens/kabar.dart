import 'dart:async';

import 'package:flutter/material.dart';

import '../art/art.dart';
import '../core/models.dart';
import '../core/session.dart';
import '../core/util.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'kirim_kabar.dart';

const _reactions = [('sayang', 'Sayang', Icons.favorite_rounded), ('peluk', 'Peluk', Icons.volunteer_activism_rounded), ('kangen', 'Kangen', Icons.cloud_rounded)];

class KabarScreen extends StatefulWidget {
  const KabarScreen({super.key, required this.active});
  final bool active;
  @override
  State<KabarScreen> createState() => _KabarScreenState();
}

class _KabarScreenState extends State<KabarScreen> {
  final List<Kabar> _posts = [];
  DailyPrompt? _prompt;
  String? _next;
  bool _loading = true;
  bool _more = false;
  String? _error;
  StreamSubscription<RealtimeEvent>? _sub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _sub = SessionScope.read(context).events.listen((e) {
        if (e.type.startsWith('kabar.')) _load(silent: true);
      });
      _load();
    });
  }

  @override
  void didUpdateWidget(covariant KabarScreen old) {
    super.didUpdateWidget(old);
    if (!old.active && widget.active) _load(silent: true);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    final api = SessionScope.read(context).api;
    if (!silent) setState(() => _loading = true);
    try {
      final r = await Future.wait([api.listKabar(limit: 20), api.promptToday()]);
      final page = r[0] as KabarPage;
      if (!mounted) return;
      setState(() {
        _posts
          ..clear()
          ..addAll(page.items);
        _next = page.nextBefore;
        _prompt = r[1] as DailyPrompt;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = errorText(e);
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_next == null || _more) return;
    setState(() => _more = true);
    try {
      final page = await SessionScope.read(context).api.listKabar(limit: 20, before: _next);
      if (!mounted) return;
      setState(() {
        _posts.addAll(page.items);
        _next = page.nextBefore;
      });
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _more = false);
    }
  }

  Future<void> _toggle(Kabar k, String kind) async {
    final s = SessionScope.read(context);
    final i = _posts.indexWhere((p) => p.id == k.id);
    if (i < 0) return;
    final mine = k.reactions.any((r) => r.userId == s.myId && r.kind == kind);
    final next = [
      ...k.reactions.where((r) => !(r.userId == s.myId && r.kind == kind)),
      if (!mine) Reaction(s.myId, kind),
    ];
    setState(() => _posts[i] = _copy(k, next));
    try {
      if (mine) {
        await s.api.removeReaction(k.id, kind);
      } else {
        await s.api.addReaction(k.id, kind);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _posts[i] = k);
        showError(context, e);
      }
    }
  }

  Kabar _copy(Kabar k, List<Reaction> r) => Kabar(
        id: k.id,
        author: k.author,
        fotoUrl: k.fotoUrl,
        selfieUrl: k.selfieUrl,
        caption: k.caption,
        mood: k.mood,
        promptId: k.promptId,
        createdAt: k.createdAt,
        reactions: r,
      );

  Future<void> _delete(Kabar k) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus kabar ini?'),
        content: const Text('Fotonya ikut terhapus dan tidak bisa dikembalikan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), style: FilledButton.styleFrom(backgroundColor: C.danger), child: const Text('Hapus')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await SessionScope.read(context).api.deleteKabar(k.id);
      if (mounted) setState(() => _posts.removeWhere((p) => p.id == k.id));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _compose() async {
    final sent = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => KirimKabarScreen(prompt: _prompt)));
    if (sent == true) _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return SafeArea(
      bottom: false,
      child: Stack(children: [
        RefreshIndicator(
          color: C.primary,
          onRefresh: () => _load(silent: true),
          child: _loading
              ? ListView(children: const [SizedBox(height: 240), Center(child: CircularProgressIndicator(color: C.primary))])
              : _error != null && _posts.isEmpty && _prompt == null
                  ? ListView(children: [SizedBox(height: 200, child: ErrorRetry(message: _error!, onRetry: _load))])
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
                      children: [
                        Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('Saling kabarin, biar dekat', style: inter(13, color: C.muted)),
                              Text('Kabar', style: fredoka(30, w: FontWeight.w700)),
                            ]),
                          ),
                          PetView(species: s.species, skin: s.pet?.outfit.skin ?? 'asli', size: 56),
                        ]),
                        const SizedBox(height: 12),
                        if (_prompt != null) _promptCard(_prompt!, s),
                        const SizedBox(height: 14),
                        if (_posts.isEmpty)
                          Panel(child: Text('Belum ada kabar. Jadi yang pertama kirim foto hari ini!', style: inter(14, color: C.sub)))
                        else
                          for (final k in _posts) ...[_post(k, s), const SizedBox(height: 14)],
                        if (_next != null)
                          Center(child: TextButton(onPressed: _more ? null : _loadMore, child: Text(_more ? 'Memuat…' : 'Muat lebih banyak'))),
                      ],
                    ),
        ),
        Positioned(
          right: 20,
          bottom: 16,
          child: FilledButton.icon(
            onPressed: _compose,
            icon: const Icon(Icons.add_a_photo_rounded, size: 20),
            label: const Text('Kirim kabar'),
            style: FilledButton.styleFrom(
              backgroundColor: C.primary,
              minimumSize: const Size(0, 52),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              textStyle: inter(15, w: FontWeight.w600),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _promptCard(DailyPrompt p, Session s) {
    Widget chip(String who, bool sent) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: sent ? const Color(0xFFDDF3E6) : Colors.white.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(999)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(sent ? Icons.check_circle_rounded : Icons.schedule_rounded, size: 14, color: sent ? const Color(0xFF1F7A4D) : C.muted),
            const SizedBox(width: 4),
            Text('$who · ${sent ? 'terkirim' : 'belum'}', style: inter(12, w: FontWeight.w600, color: sent ? const Color(0xFF1F7A4D) : C.sub)),
          ]),
        );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFFFBF0C9), borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Pertanyaan hari ini', style: inter(12, w: FontWeight.w600, color: const Color(0xFF8A5A12))),
        const SizedBox(height: 4),
        Text(p.teks, style: fredoka(18, w: FontWeight.w500, height: 1.3)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 6, children: [chip('Kamu', p.meSent), chip(s.partnerName, p.partnerSent)]),
      ]),
    );
  }

  Widget _post(Kabar k, Session s) {
    final mine = k.author.id == s.myId;
    final base = mine ? C.violet : C.rose;
    return Panel(
      padding: const EdgeInsets.all(14),
      radius: 24,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          InitialAvatar(letter: k.author.initial, color: mine ? C.violet : C.teal, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(mine ? 'Kamu' : k.author.shortName, style: inter(14, w: FontWeight.w600)),
              Text(waktuRelatif(k.createdAt), style: inter(12, color: C.muted)),
            ]),
          ),
          if (k.mood != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: C.lav, borderRadius: BorderRadius.circular(999)),
              child: Text(kapital(k.mood!), style: inter(12, w: FontWeight.w600, color: C.primaryDark)),
            ),
          if (mine)
            PopupMenuButton<String>(
              tooltip: 'Menu kabar',
              icon: const Icon(Icons.more_vert_rounded, size: 20, color: C.muted),
              onSelected: (v) {
                if (v == 'hapus') _delete(k);
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'hapus', child: Text('Hapus kabar'))],
            ),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 230,
            width: double.infinity,
            child: Stack(fit: StackFit.expand, children: [
              Image.network(
                k.fotoUrl,
                fit: BoxFit.cover,
                loadingBuilder: (c, child, p) => p == null ? child : const ColoredBox(color: C.lav, child: Center(child: CircularProgressIndicator(color: C.primary))),
                errorBuilder: (c, e, st) => const ColoredBox(color: C.lav, child: Center(child: Icon(Icons.broken_image_outlined, color: C.muted, size: 36))),
              ),
              if (k.selfieUrl != null)
                Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                    width: 64,
                    height: 84,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white, width: 2.5)),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(9.5),
                      child: Image.network(k.selfieUrl!, fit: BoxFit.cover, errorBuilder: (c, e, st) => const ColoredBox(color: C.lav)),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        if ((k.caption ?? '').isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(k.caption!, style: inter(14, height: 1.45)),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final r in _reactions) _reactBtn(k, s, r.$1, r.$2, r.$3, base),
        ]),
      ]),
    );
  }

  Widget _reactBtn(Kabar k, Session s, String kind, String label, IconData icon, Color base) {
    final mineOn = k.reactions.any((r) => r.userId == s.myId && r.kind == kind);
    final count = k.reactions.where((r) => r.kind == kind).length;
    return Semantics(
      button: true,
      toggled: mineOn,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _toggle(k, kind),
        child: AnimatedScale(
          scale: mineOn ? 1.0 : 0.98,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: mineOn ? base : Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: mineOn ? base : C.lav, width: 1.5),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 16, color: mineOn ? Colors.white : C.ink),
              const SizedBox(width: 6),
              Text(count > 0 ? '$label · $count' : label, style: inter(13, w: FontWeight.w600, color: mineOn ? Colors.white : C.ink)),
            ]),
          ),
        ),
      ),
    );
  }
}
