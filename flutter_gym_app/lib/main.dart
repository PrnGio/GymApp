import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'tema/tema_app.dart';
import 'servizi/firebase_sync_servizio.dart';
import 'servizi/memoria_locale_servizio.dart';
import 'stati/allenamento_provider.dart';
import 'stati/lingua_provider.dart';
import 'schermate/schermata_benvenuto.dart';
import 'schermate/struttura_principale.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GymApp());
}

class GymApp extends StatelessWidget {
  const GymApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => LinguaProvider()..inizializza(),
        ),
        ChangeNotifierProvider(
          create: (_) => AllenamentoProvider(
            MemoriaLocaleServizio(),
            FirebaseSyncServizio(),
          )..inizializza(),
        ),
      ],
      child: MaterialApp(
        title: 'GymApp',
        debugShowCheckedModeBanner: false,
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
          },
        ),
        theme: TemaApp.temaChiaro,
        darkTheme: TemaApp.temaScuro,
        themeMode: ThemeMode.system,
        home: Consumer<AllenamentoProvider>(
          builder: (context, provider, _) {
            if (provider.inCaricamento) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return provider.haCodiceUtente
                ? const StrutturaPrincipale()
                : const SchermataBenvenuto();
          },
        ),
      ),
    );
  }
}