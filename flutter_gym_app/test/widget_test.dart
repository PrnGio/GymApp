import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_gym_app/main.dart';
import 'package:flutter_gym_app/modelli/esercizio.dart';
import 'package:flutter_gym_app/modelli/scheda_allenamento.dart';
import 'package:flutter_gym_app/schermate/schermata_sessione_attiva.dart';
import 'package:flutter_gym_app/servizi/firebase_sync_servizio.dart';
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
    expect(lingua.t('sincronizza_ora'), 'Sync now');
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
    await tester.scrollUntilVisible(
      switchFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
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

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pump();
    expect(tester.widget<TextField>(repField).controller!.text, '13');
    expect(provider.registri.first.esercizi.first.serie.first.ripetizioni, 13);

    await tester.tap(find.byIcon(Icons.remove).first);
    await tester.pump();
    expect(tester.widget<TextField>(repField).controller!.text, '12');
    expect(provider.registri.first.esercizi.first.serie.first.ripetizioni, 12);

    await tester.enterText(repField, '0');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.remove).first);
    await tester.pump();
    expect(tester.widget<TextField>(repField).controller!.text, '0');
    expect(provider.registri.first.esercizi.first.serie.first.ripetizioni, 0);
  });

  test('FirebaseSyncServizio unisce liste per ultimaModifica e gestisce Map/List',
      () {
    final locali = [
      const Esercizio(
        id: 'e1',
        ultimaModifica: 100,
        nome: 'Locale Vecchio',
        categoria: 'Petto',
      ),
      const Esercizio(
        id: 'e2',
        ultimaModifica: 300,
        nome: 'Locale Nuovo',
        categoria: 'Schiena',
      ),
    ];
    final remoti = [
      const Esercizio(
        id: 'e1',
        ultimaModifica: 200,
        nome: 'Remoto Nuovo',
        categoria: 'Petto',
      ),
      const Esercizio(
        id: 'e2',
        ultimaModifica: 150,
        nome: 'Remoto Vecchio',
        categoria: 'Schiena',
      ),
      const Esercizio(
        id: 'e3',
        ultimaModifica: 50,
        eliminato: true,
        nome: 'Eliminato',
        categoria: 'Gambe',
      ),
    ];

    final uniti = FirebaseSyncServizio.unisciListe(locali, remoti);
    expect(uniti.length, 3);
    expect(uniti.firstWhere((e) => e.id == 'e1').nome, 'Remoto Nuovo');
    expect(uniti.firstWhere((e) => e.id == 'e2').nome, 'Locale Nuovo');
    expect(uniti.firstWhere((e) => e.id == 'e3').eliminato, isTrue);

    final daListaConNull = FirebaseSyncServizio.estraiListaDaNodo(
      [
        null,
        const Esercizio(
          id: 'e4',
          ultimaModifica: 10,
          nome: 'Da Lista',
          categoria: 'Braccia',
        ).toJson(),
      ],
      Esercizio.fromJson,
    );
    expect(daListaConNull.length, 1);
    expect(daListaConNull.first.id, 'e4');
  });

  test('Verifica codice esistente, inesistente, registrazione e sync bidirezionale',
      () async {
    Map<String, dynamic>? profiloRemoto;
    bool simulaErroreRete = false;
    Map<String, dynamic>? ultimoPutInviato;

    final mockClient = MockClient((request) async {
      if (simulaErroreRete) {
        return http.Response('Errore server', 500);
      }
      if (request.method == 'GET') {
        if (request.url.path.endsWith('/FIT-MISS23.json')) {
          return http.Response('null', 200);
        }
        return http.Response(
          profiloRemoto == null ? 'null' : jsonEncode(profiloRemoto),
          200,
        );
      }
      if (request.method == 'PUT') {
        ultimoPutInviato =
            jsonDecode(request.body) as Map<String, dynamic>;
        profiloRemoto = ultimoPutInviato;
        return http.Response(request.body, 200);
      }
      return http.Response('Method not allowed', 405);
    });

    final sync = FirebaseSyncServizio(client: mockClient);
    final provider = AllenamentoProvider(MemoriaLocaleServizio(), sync);
    await provider.inizializza();

    // Codice inesistente blocca accesso
    expect(
      await provider.verificaECollegaCodice('FIT-MISS23'),
      'errore_codice_non_trovato',
    );
    expect(provider.haCodiceUtente, isFalse);

    // Errore rete durante registrazione iniziale
    simulaErroreRete = true;
    expect(
      await provider.registraNuovoCodiceUtente('FIT-NEW234'),
      'errore_rete_sync',
    );
    expect(provider.haCodiceUtente, isFalse);

    // Registrazione nuovo utente riuscita
    simulaErroreRete = false;
    expect(await provider.registraNuovoCodiceUtente('FIT-NEW234'), isNull);
    expect(provider.codiceUtente, 'FIT-NEW234');
    expect(provider.ultimoSync, isNotNull);
    expect(ultimoPutInviato?['esercizi'], isA<Map>());

    // Aggiunge scheda remota più recente e sincronizza
    final schedaRemota = const SchedaAllenamento(
      id: 'sch_remota',
      ultimaModifica: 9999999999999,
      nome: 'Scheda Cloud',
      voci: [],
    );
    (profiloRemoto!['schede'] as Map<String, dynamic>)['sch_remota'] =
        schedaRemota.toJson();

    final syncOk = await provider.sincronizzaOra();
    expect(syncOk, isTrue);
    expect(provider.schede.any((s) => s.id == 'sch_remota'), isTrue);

    // Collegamento a codice esistente sostituisce i dati locali
    final providerSecondo = AllenamentoProvider(MemoriaLocaleServizio(), sync);
    await providerSecondo.inizializza();
    expect(await providerSecondo.verificaECollegaCodice('FIT-NEW234'), isNull);
    expect(providerSecondo.schede.any((s) => s.id == 'sch_remota'), isTrue);
  });
}
