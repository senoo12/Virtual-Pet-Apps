import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/session.dart';
import 'screens/atur_perjalanan.dart';
import 'screens/login.dart';
import 'screens/pasangkan.dart';
import 'screens/pilih_pet.dart';
import 'screens/shell.dart';
import 'screens/tunggu.dart';
import 'theme.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
  runApp(const MochiApp());
}

class MochiApp extends StatefulWidget {
  const MochiApp({super.key});
  @override
  State<MochiApp> createState() => _MochiAppState();
}

class _MochiAppState extends State<MochiApp> {
  final Session _session = Session();

  @override
  void initState() {
    super.initState();
    _session.boot();
  }

  @override
  void dispose() {
    _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: _session,
      child: MaterialApp(
        title: 'Mochi',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const RootRouter(),
      ),
    );
  }
}

/// Memilih layar awal dari status login dan `next_screen` server.
class RootRouter extends StatelessWidget {
  const RootRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    switch (s.status) {
      case AuthStatus.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator(color: C.primary)));
      case AuthStatus.signedOut:
        return const LoginScreen();
      case AuthStatus.signedIn:
        switch (s.screen) {
          case 'sambungkan':
          case 'menunggu_pasangan':
            return const PasangkanScreen();
          case 'pilih_hewan':
            return const HatchFlow();
          case 'tunggu_pembuat_kode':
            return const TungguScreen();
          default:
            return const Shell();
        }
    }
  }
}

/// Langkah 2 dan 3 bagi pembuat kode: pilih hewan, lalu atur nama & ketemuan.
class HatchFlow extends StatefulWidget {
  const HatchFlow({super.key});
  @override
  State<HatchFlow> createState() => _HatchFlowState();
}

class _HatchFlowState extends State<HatchFlow> {
  String _species = 'kucing';
  bool _atur = false;

  @override
  Widget build(BuildContext context) {
    if (_atur) {
      return AturPerjalananScreen(species: _species, onBack: () => setState(() => _atur = false));
    }
    return PilihPetScreen(
      species: _species,
      onChanged: (v) => setState(() => _species = v),
      onNext: () => setState(() => _atur = true),
    );
  }
}
