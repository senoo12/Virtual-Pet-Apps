import 'package:flutter/material.dart';

import '../theme.dart';
import '../update/update_sheet.dart';
import '../widgets/common.dart';
import 'aktivitas.dart';
import 'home.dart';
import 'kabar.dart';
import 'lemari.dart';

/// Kerangka dengan navigasi bawah: Pet, Aktivitas, Lemari, Kabar.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      SessionScope.read(context).refreshPet();
      maybeShowUpdate(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: [
        const HomeScreen(),
        AktivitasScreen(active: _tab == 1),
        LemariScreen(active: _tab == 2),
        KabarScreen(active: _tab == 3),
      ]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: C.lav))),
        padding: EdgeInsets.fromLTRB(12, 8, 12, 8 + MediaQuery.of(context).padding.bottom),
        child: Row(children: [
          _item(0, 'Pet', Icons.pets_rounded),
          _item(1, 'Aktivitas', Icons.monitor_heart_outlined),
          _item(2, 'Lemari', Icons.checkroom_rounded),
          _item(3, 'Kabar', Icons.photo_camera_outlined),
        ]),
      ),
    );
  }

  Widget _item(int i, String label, IconData icon) {
    final on = _tab == i;
    return Expanded(
      child: Semantics(
        button: true,
        selected: on,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _tab = i),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 22, color: on ? C.primary : C.muted),
              const SizedBox(height: 4),
              Text(label, style: inter(11, w: on ? FontWeight.w600 : FontWeight.w500, color: on ? C.primary : C.muted)),
            ]),
          ),
        ),
      ),
    );
  }
}
