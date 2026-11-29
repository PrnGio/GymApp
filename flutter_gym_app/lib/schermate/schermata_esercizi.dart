import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../modelli/esercizio.dart';
import '../stati/allenamento_provider.dart';
import '../stati/lingua_provider.dart';
import '../tema/tema_app.dart';

class SchermataEsercizi extends StatefulWidget {
  const SchermataEsercizi({super.key});

  @override
  State<SchermataEsercizi> createState() => _SchermataEserciziState();
}

class _SchermataEserciziState extends State<SchermataEsercizi> {
  String _categoriaSelezionata = 'Tutte';

  void _mostraDialogNuovoEsercizio(BuildContext context) {
    final lingua = context.read<LinguaProvider>();
    final controllerNome = TextEditingController();
    String categoriaScelta = Esercizio.categorieDisponibili.first;
    bool aTempo = false;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text(lingua.t('nuovo_esercizio_titolo')),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controllerNome,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: lingua.t('nome_esercizio'),
                      hintText: lingua.t('hint_nome_esercizio'),
                    ),
                    autofocus: true,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: categoriaScelta,
                    decoration: InputDecoration(
                      labelText: lingua.t('categoria'),
                    ),
                    items: Esercizio.categorieDisponibili
                        .map(
                          (cat) => DropdownMenuItem(
                            value: cat,
                            child: Text(lingua.traduciCategoria(cat)),
                          ),
                        )
                        .toList(),
                    onChanged: (valore) {
                      if (valore != null) {
                        setStateDialog(() => categoriaScelta = valore);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(lingua.t('esercizio_a_tempo')),
                    subtitle: Text(lingua.t('esercizio_a_tempo_sub')),
                    value: aTempo,
                    onChanged: (val) {
                      setStateDialog(() => aTempo = val);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(lingua.t('annulla')),
                ),
                FilledButton(
                  onPressed: () {
                    final nome = controllerNome.text.trim();
                    if (nome.isEmpty) return;

                    context.read<AllenamentoProvider>().aggiungiEsercizio(
                          nome: nome,
                          categoria: categoriaScelta,
                          aTempo: aTempo,
                        );
                    Navigator.pop(dialogContext);
                  },
                  child: Text(lingua.t('salva')),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AllenamentoProvider>();
    final lingua = context.watch<LinguaProvider>();

    if (provider.inCaricamento) {
      return const Center(child: CircularProgressIndicator());
    }

    final categorie = ['Tutte', ...Esercizio.categorieDisponibili];
    final eserciziFiltrati = _categoriaSelezionata == 'Tutte'
        ? provider.esercizi
        : provider.esercizi
            .where((e) => e.categoria == _categoriaSelezionata)
            .toList();

    return Scaffold(
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: categorie.map((cat) {
                final selezionata = cat == _categoriaSelezionata;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(lingua.traduciCategoria(cat)),
                    selected: selezionata,
                    onSelected: (_) {
                      setState(() => _categoriaSelezionata = cat);
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: eserciziFiltrati.isEmpty
                ? Center(
                    child: Text(lingua.t('nessun_esercizio_categoria')),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: eserciziFiltrati.length,
                    itemBuilder: (context, index) {
                      final esercizio = eserciziFiltrati[index];
                      final coloreCat =
                          TemaApp.coloreCategoria(esercizio.categoria);
                      final isPersonalizzato =
                          !esercizio.id.startsWith('def_');
                      final nomeCategoriaTradotta =
                          lingua.traduciCategoria(esercizio.categoria);

                      return Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: coloreCat.withValues(alpha: 0.15),
                            child: Text(
                              TemaApp.siglaCategoria(
                                esercizio.categoria,
                                inglese: lingua.isInglese,
                              ),
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: coloreCat,
                              ),
                            ),
                          ),
                          title: Text(
                            lingua.nomeEsercizio(esercizio),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            esercizio.aTempo
                                ? '$nomeCategoriaTradotta • ${lingua.t('a_tempo_badge')}'
                                : nomeCategoriaTradotta,
                          ),
                          trailing: isPersonalizzato
                              ? IconButton(
                                  tooltip: lingua.t('elimina_esercizio'),
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () {
                                    provider.eliminaEsercizio(esercizio.id);
                                  },
                                )
                              : null,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostraDialogNuovoEsercizio(context),
        icon: const Icon(Icons.add),
        label: Text(lingua.t('nuovo_esercizio')),
      ),
    );
  }
}