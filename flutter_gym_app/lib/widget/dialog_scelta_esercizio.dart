import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../modelli/esercizio.dart';
import '../stati/lingua_provider.dart';
import '../tema/tema_app.dart';

/// Campo cliccabile che apre [DialogSceltaEsercizio] per selezionare un esercizio.
class CampoSceltaEsercizio extends StatelessWidget {
  final List<Esercizio> esercizi;
  final Esercizio esercizioSelezionato;
  final ValueChanged<Esercizio> onSelected;

  const CampoSceltaEsercizio({
    super.key,
    required this.esercizi,
    required this.esercizioSelezionato,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final scelto = await DialogSceltaEsercizio.mostra(
          context,
          esercizi: esercizi,
          esercizioSelezionatoId: esercizioSelezionato.id,
        );
        if (scelto != null) onSelected(scelto);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: lingua.t('esercizio'),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(
          '${lingua.nomeEsercizio(esercizioSelezionato)} (${lingua.traduciCategoria(esercizioSelezionato.categoria)})',
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class DialogSceltaEsercizio extends StatefulWidget {
  final List<Esercizio> esercizi;
  final String? esercizioSelezionatoId;

  const DialogSceltaEsercizio({
    super.key,
    required this.esercizi,
    this.esercizioSelezionatoId,
  });

  static Future<Esercizio?> mostra(
    BuildContext context, {
    required List<Esercizio> esercizi,
    String? esercizioSelezionatoId,
  }) {
    return showDialog<Esercizio>(
      context: context,
      builder: (_) => DialogSceltaEsercizio(
        esercizi: esercizi,
        esercizioSelezionatoId: esercizioSelezionatoId,
      ),
    );
  }

  @override
  State<DialogSceltaEsercizio> createState() => _DialogSceltaEsercizioState();
}

class _DialogSceltaEsercizioState extends State<DialogSceltaEsercizio> {
  String _categoriaFiltro = 'Tutte';

  Widget _intestazioneCategoria(
    String categoria,
    LinguaProvider lingua,
    ColorScheme colorScheme,
  ) {
    final colore = TemaApp.coloreCategoria(categoria);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: colore.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              TemaApp.siglaCategoria(categoria, inglese: lingua.isInglese),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: colore,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            lingua.traduciCategoria(categoria).toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final lingua = context.watch<LinguaProvider>();
    final categorieFiltro = ['Tutte', ...Esercizio.categorieDisponibili];
    final categorieDaMostrare = _categoriaFiltro == 'Tutte'
        ? Esercizio.categorieDisponibili
        : [_categoriaFiltro];

    final List<Widget> elementiRaggruppati = [];
    for (final categoria in categorieDaMostrare) {
      final eserciziCategoria =
          widget.esercizi.where((e) => e.categoria == categoria).toList();
      if (eserciziCategoria.isEmpty) continue;

      elementiRaggruppati.add(
        _intestazioneCategoria(categoria, lingua, colorScheme),
      );

      for (final esercizio in eserciziCategoria) {
        final isSelezionato = esercizio.id == widget.esercizioSelezionatoId;
        elementiRaggruppati.add(
          Card(
            margin: const EdgeInsets.symmetric(vertical: 3),
            color: isSelezionato ? colorScheme.primaryContainer : null,
            child: ListTile(
              dense: true,
              title: Text(
                lingua.nomeEsercizio(esercizio),
                style: TextStyle(
                  fontWeight:
                      isSelezionato ? FontWeight.bold : FontWeight.w500,
                  color: isSelezionato ? colorScheme.onPrimaryContainer : null,
                ),
              ),
              trailing: isSelezionato
                  ? Icon(Icons.check, color: colorScheme.onPrimaryContainer)
                  : const Icon(Icons.chevron_right, size: 18),
              onTap: () => Navigator.pop(context, esercizio),
            ),
          ),
        );
      }
    }

    return AlertDialog(
      title: Text(lingua.t('scegli_esercizio')),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 460),
        child: SizedBox(
          width: double.maxFinite,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: categorieFiltro.map((cat) {
                  return ChoiceChip(
                    label: Text(lingua.traduciCategoria(cat)),
                    selected: _categoriaFiltro == cat,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _categoriaFiltro = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: elementiRaggruppati.isEmpty
                    ? Center(
                        child: Text(lingua.t('nessun_esercizio_categoria')),
                      )
                    : ListView(children: elementiRaggruppati),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(lingua.t('chiudi')),
        ),
      ],
    );
  }
}
