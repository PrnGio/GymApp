import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_gym_app/main.dart';
import 'package:flutter_gym_app/modelli/scheda_allenamento.dart';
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

  test('AllenamentoProvider gestisce esercizi, schede e storico', () async {
    final provider = AllenamentoProvider(MemoriaLocaleServizio());
    await provider.inizializza();

    expect(provider.esercizi, isNotEmpty);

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
  });
}
