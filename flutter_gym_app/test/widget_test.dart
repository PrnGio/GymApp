import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_gym_app/main.dart';
import 'package:flutter_gym_app/modelli/scheda_allenamento.dart';
import 'package:flutter_gym_app/schermate/schermata_sessione_attiva.dart';
import 'package:flutter_gym_app/servizi/memoria_locale_servizio.dart';
import 'package:flutter_gym_app/stati/allenamento_provider.dart';
import 'package:flutter_gym_app/stati/lingua_provider.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Primo avvio mostra la schermata di benvenuto', (tester) async {
    await tester.pumpWidget(const GymApp());
    await tester.pumpAndSettle();

    expect(find.text('GymApp'), findsOneWidget);
    expect(find.text('Inizia con questo codice'), findsOneWidget);
  });

  testWidgets('Con codice utente salvato mostra la navigazione principale', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'codice_utente_fit_v1': 'FIT-ABC234',
    });

    await tester.pumpWidget(const GymApp());
    await tester.pumpAndSettle();

    expect(find.text('Registro'), findsWidgets);
    expect(find.text('Avvio rapido'), findsOneWidget);
  });

  test('AllenamentoProvider gestisce esercizi, schede, storico e suono timer',
      () async {
    final provider = AllenamentoProvider(MemoriaLocaleServizio());
    await provider.inizializza();

    expect(provider.esercizi, isNotEmpty);
    expect(provider.suonoTimerAttivo, isTrue);

    await provider.impostaSuonoTimer(false);
    expect(provider.suonoTimerAttivo, isFalse);

    final providerRicaricato = AllenamentoProvider(MemoriaLocaleServizio());
    await providerRicaricato.inizializza();
    expect(providerRicaricato.suonoTimerAttivo, isFalse);

    final esercizio = provider.esercizi.first;
    await provider.salvaScheda(
      nome: 'Scheda Test',
      voci: [
        VoceScheda(
          esercizioId: esercizio.id,
          nomeEsercizio: esercizio.nome,
          serie: 3,
          ripetizioni: 10,
          pesoTarget: 50,
        ),
      ],
    );
    expect(provider.schede.length, 1);

    final registro = await provider.avviaAllenamentoDaScheda(
      provider.schede.first,
    );
    expect(provider.registri.length, 1);
    expect(registro.esercizi.first.serie.length, 3);

    expect(AllenamentoProvider.normalizzaCodiceFit('a1b2c3'), 'FIT-A1B2C3');
    expect(AllenamentoProvider.normalizzaCodiceFit('abc'), isNull);
  });

  test('LinguaProvider traduce correttamente IT/EN', () async {
    final lingua = LinguaProvider();
    await lingua.inizializza();

    expect(lingua.isInglese, isFalse);
    expect(lingua.traduciCategoria('Petto'), 'Petto');

    await lingua.impostaLingua('en');
    expect(lingua.isInglese, isTrue);
    expect(lingua.traduciCategoria('Petto'), 'Chest');
    expect(lingua.nomeEsercizioDaId('def_rematore', 'Rematore'), 'Dumbbell Row');
    expect(lingua.t('impostazioni_suono_timer_titolo'), 'Timer end sound');
  });

  testWidgets('Switch suono fine timer in Impostazioni aggiorna il provider', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'codice_utente_fit_v1': 'FIT-ABC234',
    });

    await tester.pumpWidget(const GymApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Impostazioni'));
    await tester.pumpAndSettle();

    final switchFinder = find.byType(SwitchListTile);
    await tester.ensureVisible(switchFinder);
    await tester.pumpAndSettle();

    expect(find.text('Suono fine timer'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);
  });

  testWidgets(
      'Tasti - e + ripetizioni aggiornano controller e serie senza overflow su schermo stretto',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = AllenamentoProvider(MemoriaLocaleServizio());
    await provider.inizializza();
    final lingua = LinguaProvider();
    await lingua.inizializza();

    final esercizio = provider.esercizi.first;
    await provider.salvaScheda(
      nome: 'Test Narrow',
      voci: [
        VoceScheda(
          esercizioId: esercizio.id,
          nomeEsercizio: esercizio.nome,
          serie: 1,
          ripetizioni: 12,
          pesoTarget: 40,
        ),
      ],
    );
    final registro =
        await provider.avviaAllenamentoDaScheda(provider.schede.first);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: lingua),
          ChangeNotifierProvider.value(value: provider),
        ],
        child: MaterialApp(
          home: SchermataSessioneAttiva(registroId: registro.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final repField = find.byType(TextField).at(1);

    // Campo vuoto -> tocca '+' partendo dal suggerito (12) -> 13
    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pump();
    expect(tester.widget<TextField>(repField).controller!.text, '13');
    expect(provider.registri.first.esercizi.first.serie.first.ripetizioni, 13);

    // Tocca '-' -> 12
    await tester.tap(find.byIcon(Icons.remove).first);
    await tester.pump();
    expect(tester.widget<TextField>(repField).controller!.text, '12');
    expect(provider.registri.first.esercizi.first.serie.first.ripetizioni, 12);

    // Imposta a 0 e verifica che non scenda sotto 0
    await tester.enterText(repField, '0');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.remove).first);
    await tester.pump();
    expect(tester.widget<TextField>(repField).controller!.text, '0');
    expect(provider.registri.first.esercizi.first.serie.first.ripetizioni, 0);
  });
}
