import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../stati/allenamento_provider.dart';
import '../stati/lingua_provider.dart';
import '../widget/ui_helpers.dart';
import 'schermata_esercizi.dart';
import 'schermata_impostazioni.dart';
import 'schermata_registro.dart';
import 'schermata_schede.dart';

class StrutturaPrincipale extends StatefulWidget {
  const StrutturaPrincipale({super.key});

  @override
  State<StrutturaPrincipale> createState() => _StrutturaPrincipaleState();
}

class _StrutturaPrincipaleState extends State<StrutturaPrincipale> {
  int _indiceCorrente = 2;

  static const List<Widget> _schermate = [
    SchermataEsercizi(),
    SchermataSchede(),
    SchermataRegistro(),
    SchermataImpostazioni(),
  ];

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();
    final provider = context.watch<AllenamentoProvider>();

    final titoli = [
      lingua.t('tab_esercizi'),
      lingua.t('tab_schede'),
      lingua.t('tab_registro'),
      lingua.t('tab_impostazioni'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titoli[_indiceCorrente]),
        actions: [
          IconButton(
            tooltip: provider.inSincronizzazione
                ? lingua.t('sincronizzazione_in_corso')
                : lingua.t('sincronizza_ora'),
            onPressed: provider.inSincronizzazione
                ? null
                : () => eseguiSyncConFeedback(context),
            icon: provider.inSincronizzazione
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    provider.erroreSync != null
                        ? Icons.cloud_off_rounded
                        : Icons.cloud_sync_outlined,
                  ),
          ),
        ],
      ),
      body: _schermate[_indiceCorrente],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indiceCorrente,
        onDestinationSelected: (nuovoIndice) {
          setState(() => _indiceCorrente = nuovoIndice);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.fitness_center_outlined),
            selectedIcon: const Icon(Icons.fitness_center),
            label: lingua.t('tab_esercizi'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.list_alt_outlined),
            selectedIcon: const Icon(Icons.list_alt),
            label: lingua.t('tab_schede'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.history_outlined),
            selectedIcon: const Icon(Icons.history),
            label: lingua.t('tab_registro'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: lingua.t('tab_impostazioni'),
          ),
        ],
      ),
    );
  }
}
