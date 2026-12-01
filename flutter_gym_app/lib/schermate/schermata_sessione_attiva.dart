import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../modelli/esercizio.dart';
import '../modelli/registro_allenamento.dart';
import '../stati/allenamento_provider.dart';
import '../stati/lingua_provider.dart';
import '../widget/barra_timer.dart';
import '../widget/dialog_scelta_esercizio.dart';
import '../widget/ui_helpers.dart';

class SchermataSessioneAttiva extends StatefulWidget {
  final String registroId;

  const SchermataSessioneAttiva({super.key, required this.registroId});

  @override
  State<SchermataSessioneAttiva> createState() =>
      _SchermataSessioneAttivaState();
}

class _SchermataSessioneAttivaState extends State<SchermataSessioneAttiva> {
  final ControllerTimer _timerController = ControllerTimer();

  @override
  void dispose() {
    _timerController.dispose();
    super.dispose();
  }

  Future<void> _aggiungiEsercizio(
    AllenamentoProvider provider,
    RegistroAllenamento registro,
  ) async {
    final esercizi = provider.esercizi;
    if (esercizi.isEmpty) return;

    final nuovo = await showDialog<EsercizioSvolto>(
      context: context,
      builder: (_) => _DialogAggiungiEsercizio(eserciziDisponibili: esercizi),
    );
    if (nuovo == null) return;

    await provider.aggiornaRegistro(
      registro.copyWith(esercizi: [...registro.esercizi, nuovo]),
    );
  }

  void _aggiornaEsercizio(
    AllenamentoProvider provider,
    RegistroAllenamento registro,
    int idxEs,
    EsercizioSvolto esercizioAggiornato,
  ) {
    final lista = List<EsercizioSvolto>.from(registro.esercizi);
    lista[idxEs] = esercizioAggiornato;
    provider.aggiornaRegistro(registro.copyWith(esercizi: lista));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AllenamentoProvider>();
    final lingua = context.watch<LinguaProvider>();
    final indiceRegistro = provider.registri.indexWhere(
      (r) => r.id == widget.registroId,
    );

    if (indiceRegistro == -1) {
      return Scaffold(
        appBar: AppBar(title: Text(lingua.t('sessione'))),
        body: Center(child: Text(lingua.t('allenamento_non_trovato'))),
      );
    }

    final registro = provider.registri[indiceRegistro];
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(registro.titolo),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () async {
                await provider.aggiornaRegistro(
                  registro.copyWith(completato: true),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(lingua.t('allenamento_salvato'))),
                  );
                  Navigator.pop(context);
                }
              },
              icon: const Icon(Icons.flag_rounded),
              label: Text(
                registro.completato ? lingua.t('salva') : lingua.t('termina'),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          BarraTimer(controller: _timerController),
          Expanded(
            child: registro.esercizi.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.fitness_center_outlined,
                            size: 48,
                            color: colorScheme.outline,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            lingua.t('sessione_libera_vuota'),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    itemCount: registro.esercizi.length,
                    itemBuilder: (_, idxEs) {
                      final esercizio = registro.esercizi[idxEs];
                      return _CardEsercizioSessione(
                        registroId: registro.id,
                        esercizio: esercizio,
                        isATempo:
                            provider.isEsercizioATempo(esercizio.esercizioId),
                        onAggiorna: (aggiornato) => _aggiornaEsercizio(
                          provider,
                          registro,
                          idxEs,
                          aggiornato,
                        ),
                        onRimuovi: () {
                          final lista =
                              List<EsercizioSvolto>.from(registro.esercizi)
                                ..removeAt(idxEs);
                          provider.aggiornaRegistro(
                            registro.copyWith(esercizi: lista),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _aggiungiEsercizio(provider, registro),
        icon: const Icon(Icons.add),
        label: Text(lingua.t('aggiungi_esercizio')),
      ),
    );
  }
}

class _CardEsercizioSessione extends StatelessWidget {
  final String registroId;
  final EsercizioSvolto esercizio;
  final bool isATempo;
  final ValueChanged<EsercizioSvolto> onAggiorna;
  final VoidCallback onRimuovi;

  const _CardEsercizioSessione({
    required this.registroId,
    required this.esercizio,
    required this.isATempo,
    required this.onAggiorna,
    required this.onRimuovi,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AllenamentoProvider>();
    final lingua = context.watch<LinguaProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    lingua.nomeEsercizioDaId(
                      esercizio.esercizioId,
                      esercizio.nomeEsercizio,
                    ),
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: lingua.t('rimuovi_da_sessione'),
                  icon: const Icon(Icons.close),
                  onPressed: onRimuovi,
                ),
              ],
            ),
            if (esercizio.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${lingua.t('note_prefisso')}: ${esercizio.note}',
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 34,
                    child: Text(
                      lingua.t('serie'),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 2,
                    child: Text(
                      lingua.t('peso_kg'),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: Text(
                      isATempo
                          ? lingua.t('secondi_unita')
                          : lingua.t('ripetizioni'),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 40,
                    child: Center(
                      child: Text(
                        lingua.t('fatto'),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            ...List.generate(esercizio.serie.length, (idxSerie) {
              final serie = esercizio.serie[idxSerie];
              final precedente = provider.suggerimentoPrecedente(
                esercizioId: esercizio.esercizioId,
                indiceSerie: idxSerie,
                escludiRegistroId: registroId,
              );

              final pesoSuggerito = (precedente != null && precedente.peso > 0)
                  ? precedente.peso
                  : (serie.peso > 0 ? serie.peso : null);
              final repSuggerite =
                  (precedente != null && precedente.ripetizioni > 0)
                      ? precedente.ripetizioni
                      : (serie.ripetizioni > 0 ? serie.ripetizioni : null);

              return _RigaSerie(
                registroId: registroId,
                esercizioId: esercizio.esercizioId,
                indiceSerie: idxSerie,
                serie: serie,
                isATempo: isATempo,
                pesoSuggerito: pesoSuggerito,
                repSuggerite: repSuggerite,
                onCambiaSerie: (nuovaSerie) {
                  final serieAggiornate =
                      List<SerieSvolta>.from(esercizio.serie);
                  serieAggiornate[idxSerie] = nuovaSerie;
                  onAggiorna(esercizio.copyWith(serie: serieAggiornate));
                },
              );
            }),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (esercizio.serie.length > 1)
                  TextButton.icon(
                    onPressed: () {
                      final serieAggiornate =
                          List<SerieSvolta>.from(esercizio.serie)..removeLast();
                      onAggiorna(esercizio.copyWith(serie: serieAggiornate));
                    },
                    icon: const Icon(Icons.remove, size: 18),
                    label: Text(lingua.t('togli_serie')),
                  ),
                TextButton.icon(
                  onPressed: () {
                    final serieAggiornate =
                        List<SerieSvolta>.from(esercizio.serie)
                          ..add(const SerieSvolta());
                    onAggiorna(esercizio.copyWith(serie: serieAggiornate));
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(lingua.t('aggiungi_serie')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RigaSerie extends StatefulWidget {
  final String registroId;
  final String esercizioId;
  final int indiceSerie;
  final SerieSvolta serie;
  final bool isATempo;
  final double? pesoSuggerito;
  final int? repSuggerite;
  final ValueChanged<SerieSvolta> onCambiaSerie;

  const _RigaSerie({
    required this.registroId,
    required this.esercizioId,
    required this.indiceSerie,
    required this.serie,
    required this.isATempo,
    required this.pesoSuggerito,
    required this.repSuggerite,
    required this.onCambiaSerie,
  });

  @override
  State<_RigaSerie> createState() => _RigaSerieState();
}

class _RigaSerieState extends State<_RigaSerie> {
  late final TextEditingController _pesoCtrl;
  late final TextEditingController _repCtrl;

  String _testoPesoIniziale(SerieSvolta s) =>
      s.completata && s.peso > 0 ? formattaPeso(s.peso) : '';

  String _testoRepIniziale(SerieSvolta s) =>
      s.completata && s.ripetizioni > 0 ? s.ripetizioni.toString() : '';

  @override
  void initState() {
    super.initState();
    _pesoCtrl = TextEditingController(text: _testoPesoIniziale(widget.serie));
    _repCtrl = TextEditingController(text: _testoRepIniziale(widget.serie));
  }

  @override
  void didUpdateWidget(covariant _RigaSerie oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.registroId != widget.registroId ||
        oldWidget.esercizioId != widget.esercizioId ||
        oldWidget.indiceSerie != widget.indiceSerie) {
      _pesoCtrl.text = _testoPesoIniziale(widget.serie);
      _repCtrl.text = _testoRepIniziale(widget.serie);
    }
  }

  @override
  void dispose() {
    _pesoCtrl.dispose();
    _repCtrl.dispose();
    super.dispose();
  }

  void _modificaRipetizioni(int delta) {
    final testo = _repCtrl.text.trim();
    final valoreBase = testo.isEmpty
        ? (widget.repSuggerite ?? (widget.isATempo ? 45 : 10))
        : (int.tryParse(testo) ?? 0);
    final nuovoValore = (valoreBase + delta).clamp(0, 9999);
    _repCtrl.text = nuovoValore.toString();
    widget.onCambiaSerie(widget.serie.copyWith(ripetizioni: nuovoValore));
  }

  Widget _bottoneStep({
    required IconData icona,
    required VoidCallback onTap,
    required ColorScheme colorScheme,
  }) {
    return SizedBox(
      width: 26,
      height: 36,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icona, size: 16, color: colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hintStyle = TextStyle(
      color: colorScheme.onSurface.withValues(alpha: 0.38),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: CircleAvatar(
              radius: 15,
              backgroundColor: widget.serie.completata
                  ? colorScheme.primaryContainer
                  : colorScheme.surfaceContainerHighest,
              child: Text(
                '${widget.indiceSerie + 1}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: widget.serie.completata
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 2,
            child: TextField(
              controller: _pesoCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                hintText: widget.pesoSuggerito != null
                    ? formattaPeso(widget.pesoSuggerito!)
                    : '0',
                hintStyle: hintStyle,
              ),
              onChanged: (val) => widget.onCambiaSerie(
                widget.serie.copyWith(peso: parsePeso(val) ?? 0),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                _bottoneStep(
                  icona: Icons.remove,
                  onTap: () => _modificaRipetizioni(-1),
                  colorScheme: colorScheme,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextField(
                    controller: _repCtrl,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 10,
                      ),
                      hintText: widget.repSuggerite != null
                          ? widget.repSuggerite.toString()
                          : (widget.isATempo ? '45' : '10'),
                      hintStyle: hintStyle,
                    ),
                    onChanged: (val) => widget.onCambiaSerie(
                      widget.serie.copyWith(
                        ripetizioni: int.tryParse(val.trim()) ?? 0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                _bottoneStep(
                  icona: Icons.add,
                  onTap: () => _modificaRipetizioni(1),
                  colorScheme: colorScheme,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: 40,
            child: Checkbox(
              value: widget.serie.completata,
              onChanged: (spuntata) {
                final nuovoStato = spuntata ?? false;
                double pesoFinale = parsePeso(_pesoCtrl.text) ?? 0;
                int repFinali = int.tryParse(_repCtrl.text.trim()) ?? 0;

                if (nuovoStato) {
                  if (_pesoCtrl.text.trim().isEmpty &&
                      widget.pesoSuggerito != null) {
                    pesoFinale = widget.pesoSuggerito!;
                    _pesoCtrl.text = formattaPeso(pesoFinale);
                  }
                  if (_repCtrl.text.trim().isEmpty &&
                      widget.repSuggerite != null) {
                    repFinali = widget.repSuggerite!;
                    _repCtrl.text = repFinali.toString();
                  }
                }

                widget.onCambiaSerie(
                  widget.serie.copyWith(
                    peso: pesoFinale,
                    ripetizioni: repFinali,
                    completata: nuovoStato,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogAggiungiEsercizio extends StatefulWidget {
  final List<Esercizio> eserciziDisponibili;

  const _DialogAggiungiEsercizio({required this.eserciziDisponibili});

  @override
  State<_DialogAggiungiEsercizio> createState() =>
      _DialogAggiungiEsercizioState();
}

class _DialogAggiungiEsercizioState extends State<_DialogAggiungiEsercizio> {
  late Esercizio _esercizioScelto = widget.eserciziDisponibili.first;
  final _serieCtrl = TextEditingController(text: '3');

  @override
  void dispose() {
    _serieCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();

    return AlertDialog(
      title: Text(lingua.t('aggiungi_esercizio_sessione')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CampoSceltaEsercizio(
            esercizi: widget.eserciziDisponibili,
            esercizioSelezionato: _esercizioScelto,
            onSelected: (scelto) => setState(() => _esercizioScelto = scelto),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _serieCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: lingua.t('numero_serie')),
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
            final numSerie = int.tryParse(_serieCtrl.text.trim()) ?? 3;
            Navigator.pop(
              context,
              EsercizioSvolto(
                esercizioId: _esercizioScelto.id,
                nomeEsercizio: _esercizioScelto.nome,
                serie: List.generate(
                  numSerie > 0 ? numSerie : 1,
                  (_) => const SerieSvolta(),
                ),
              ),
            );
          },
          child: Text(lingua.t('aggiungi')),
        ),
      ],
    );
  }
}
