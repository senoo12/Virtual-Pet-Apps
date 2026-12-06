import 'dart:async';

import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/common.dart';

/// Pengguna yang masuk pakai kode menunggu pembuat kode memilih hewan.
class TungguScreen extends StatefulWidget {
  const TungguScreen({super.key});
  @override
  State<TungguScreen> createState() => _TungguScreenState();
}

class _TungguScreenState extends State<TungguScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _bob =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat(reverse: true);
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    // Event realtime `pet.updated` juga bisa datang; polling jadi cadangan.
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => SessionScope.read(context).refreshMe());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(children: [
            const Spacer(),
            Container(
              width: 220,
              height: 220,
              decoration: const BoxDecoration(color: C.lav, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: AnimatedBuilder(
                animation: _bob,
                builder: (_, c) => Transform.translate(offset: Offset(0, -8 * Curves.easeInOut.transform(_bob.value)), child: c),
                child: const Icon(Icons.egg_outlined, size: 96, color: C.primary),
              ),
            ),
            const SizedBox(height: 28),
            Text('Tersambung dengan ${s.partnerName}!', textAlign: TextAlign.center, style: fredoka(26, w: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
              'Tinggal tunggu ${s.partnerName} memilih hewan dan memberinya nama. Layar ini pindah sendiri begitu telurnya menetas.',
              textAlign: TextAlign.center,
              style: inter(14, color: C.sub, height: 1.5),
            ),
            const Spacer(),
            GhostButton(label: 'Keluar', onPressed: () => s.signOut()),
          ]),
        ),
      ),
    );
  }
}
