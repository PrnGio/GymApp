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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AllenamentoProvider>();
    final lingua = context.watch<LinguaProvider>();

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
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(lingua.traduciCategoria(cat)),
                    selected: cat == _categoriaSelezionata,
                    onSelected: (_) =>
                        setState(() => _categoriaSelezionata = cat),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: eserciziFiltrati.isEmpty
                ? Center(child: Text(lingua.t('nessun_esercizio_categoria')))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: eserciziFiltrati.length,
                    itemBuilder: (context, index) {
                      final esercizio = eserciziFiltrati[index];
                      final coloreCat =
                          TemaApp.coloreCategoria(esercizio.categoria);
                      final nomeCategoria =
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
                                ? '$nomeCategoria • ${lingua.t('a_tempo_badge')}'
                                : nomeCategoria,
                          ),
                          trailing: !esercizio.id.startsWith('def_')
                              ? IconButton(
                                  tooltip: lingua.t('elimina_esercizio'),
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => provider
                                      .eliminaEsercizio(esercizio.id),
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
        onPressed: () => showDialog(
          context: context,
          builder: (_) => const _DialogNuovoEsercizio(),
        ),
        icon: const Icon(Icons.add),
        label: Text(lingua.t('nuovo_esercizio')),
      ),
    );
  }
}

class _DialogNuovoEsercizio extends StatefulWidget {
  const _DialogNuovoEsercizio();

  @override
  State<_DialogNuovoEsercizio> createState() => _DialogNuovoEsercizioState();
}

class _DialogNuovoEsercizioState extends State<_DialogNuovoEsercizio> {
  final _nomeCtrl = TextEditingController();
  String _categoria = Esercizio.categorieDisponibili.first;
  bool _aTempo = false;

  @override
  void dispose() {
    _nomeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();

    return AlertDialog(
      title: Text(lingua.t('nuovo_esercizio_titolo')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nomeCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: lingua.t('nome_esercizio'),
              hintText: lingua.t('hint_nome_esercizio'),
            ),
            autofocus: true,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _categoria,
            decoration: InputDecoration(labelText: lingua.t('categoria')),
            items: Esercizio.categorieDisponibili
                .map(
                  (cat) => DropdownMenuItem(
                    value: cat,
                    child: Text(lingua.traduciCategoria(cat)),
                  ),
                )
                .toList(),
            onChanged: (valore) {
              if (valore != null) setState(() => _categoria = valore);
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(lingua.t('esercizio_a_tempo')),
            subtitle: Text(lingua.t('esercizio_a_tempo_sub')),
            value: _aTempo,
            onChanged: (val) => setState(() => _aTempo = val),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(lingua.t('annulla')),
        ),
        FilledButton(
          onPressed: () {
            final nome = _nomeCtrl.text.trim();
            if (nome.isEmpty) return;

            context.read<AllenamentoProvider>().aggiungiEsercizio(
                  nome: nome,
                  categoria: _categoria,
                  aTempo: _aTempo,
                );
            Navigator.pop(context);
          },
          child: Text(lingua.t('salva')),
        ),
      ],
    );
  }
}
