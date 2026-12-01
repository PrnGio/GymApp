import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../modelli/esercizio.dart';
import '../modelli/scheda_allenamento.dart';
import '../stati/allenamento_provider.dart';
import '../stati/lingua_provider.dart';
import '../widget/dialog_scelta_esercizio.dart';
import '../widget/ui_helpers.dart';

class SchermataModificaScheda extends StatefulWidget {
  final SchedaAllenamento? schedaEsistente;

  const SchermataModificaScheda({super.key, this.schedaEsistente});

  @override
  State<SchermataModificaScheda> createState() =>
      _SchermataModificaSchedaState();
}

class _SchermataModificaSchedaState extends State<SchermataModificaScheda> {
  late final TextEditingController _nomeSchedaController =
      TextEditingController(text: widget.schedaEsistente?.nome ?? '');
  late final List<VoceScheda> _voci =
      List<VoceScheda>.from(widget.schedaEsistente?.voci ?? []);

  @override
  void dispose() {
    _nomeSchedaController.dispose();
    super.dispose();
  }

  Future<void> _apriDialogVoce({
    VoceScheda? voceEsistente,
    int? indiceModifica,
  }) async {
    final esercizi = context.read<AllenamentoProvider>().esercizi;
    if (esercizi.isEmpty) return;

    final risultato = await showDialog<VoceScheda>(
      context: context,
      builder: (_) => _DialogVoceScheda(
        eserciziDisponibili: esercizi,
        voceEsistente: voceEsistente,
      ),
    );
    if (risultato == null) return;

    setState(() {
      if (indiceModifica != null) {
        _voci[indiceModifica] = risultato;
      } else {
        _voci.add(risultato);
      }
    });
  }

  Future<void> _salvaScheda() async {
    final lingua = context.read<LinguaProvider>();
    final nome = _nomeSchedaController.text.trim();
    if (nome.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(lingua.t('err_nome_scheda'))),
      );
      return;
    }
    if (_voci.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(lingua.t('err_almeno_un_esercizio'))),
      );
      return;
    }

    await context.read<AllenamentoProvider>().salvaScheda(
          idEsistente: widget.schedaEsistente?.id,
          nome: nome,
          voci: _voci,
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();
    final provider = context.watch<AllenamentoProvider>();
    final isModifica = widget.schedaEsistente != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isModifica
              ? lingua.t('modifica_scheda')
              : lingua.t('nuova_scheda_titolo'),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: _salvaScheda,
              icon: const Icon(Icons.check),
              label: Text(lingua.t('salva')),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        children: [
          TextField(
            controller: _nomeSchedaController,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: lingua.t('nome_scheda'),
              hintText: lingua.t('hint_nome_scheda'),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${lingua.t('tab_esercizi')} (${_voci.length})',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              OutlinedButton.icon(
                onPressed: () => _apriDialogVoce(),
                icon: const Icon(Icons.add),
                label: Text(lingua.t('aggiungi_esercizio')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_voci.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.fitness_center_outlined,
                      size: 36,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      lingua.t('nessun_esercizio_scheda'),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(_voci.length, (index) {
              final voce = _voci[index];
              final isATempo = provider.isEsercizioATempo(voce.esercizioId);
              final unita = isATempo
                  ? 's'
                  : ' ${lingua.t('ripetizioni').toLowerCase()}';
              final dettaglioPeso = voce.pesoTarget > 0
                  ? ' • ${formattaPeso(voce.pesoTarget)} kg'
                  : '';

              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(child: Text('${index + 1}')),
                  title: Text(
                    lingua.nomeEsercizioDaId(
                      voce.esercizioId,
                      voce.nomeEsercizio,
                    ),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${voce.serie} ${lingua.t('serie').toLowerCase()} x ${voce.ripetizioni}$unita$dettaglioPeso',
                      ),
                      if (voce.note.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '${lingua.t('note_prefisso')}: ${voce.note}',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  onTap: () => _apriDialogVoce(
                    voceEsistente: voce,
                    indiceModifica: index,
                  ),
                  trailing: IconButton(
                    tooltip: lingua.t('rimuovi_dalla_scheda'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => setState(() => _voci.removeAt(index)),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _DialogVoceScheda extends StatefulWidget {
  final List<Esercizio> eserciziDisponibili;
  final VoceScheda? voceEsistente;

  const _DialogVoceScheda({
    required this.eserciziDisponibili,
    this.voceEsistente,
  });

  @override
  State<_DialogVoceScheda> createState() => _DialogVoceSchedaState();
}

class _DialogVoceSchedaState extends State<_DialogVoceScheda> {
  late Esercizio _esercizioScelto;
  late final TextEditingController _serieCtrl;
  late final TextEditingController _repCtrl;
  late final TextEditingController _pesoCtrl;
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    final voce = widget.voceEsistente;
    _esercizioScelto = widget.eserciziDisponibili.firstWhere(
      (e) => e.id == voce?.esercizioId,
      orElse: () => widget.eserciziDisponibili.first,
    );
    _serieCtrl = TextEditingController(text: (voce?.serie ?? 3).toString());
    _repCtrl =
        TextEditingController(text: (voce?.ripetizioni ?? 10).toString());
    _pesoCtrl = TextEditingController(
      text: voce != null && voce.pesoTarget > 0
          ? formattaPeso(voce.pesoTarget)
          : '',
    );
    _noteCtrl = TextEditingController(text: voce?.note ?? '');
  }

  @override
  void dispose() {
    _serieCtrl.dispose();
    _repCtrl.dispose();
    _pesoCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();

    return AlertDialog(
      title: Text(
        widget.voceEsistente == null
            ? lingua.t('aggiungi_esercizio')
            : lingua.t('modifica_esercizio'),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CampoSceltaEsercizio(
              esercizi: widget.eserciziDisponibili,
              esercizioSelezionato: _esercizioScelto,
              onSelected: (scelto) => setState(() => _esercizioScelto = scelto),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _serieCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: lingua.t('serie')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _repCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _esercizioScelto.aTempo
                          ? lingua.t('secondi')
                          : lingua.t('ripetizioni'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pesoCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: lingua.t('peso_target_opz'),
                hintText: lingua.t('hint_peso'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: lingua.t('note_opz'),
                hintText: lingua.t('hint_note'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(lingua.t('annulla')),
        ),
        FilledButton(
          onPressed: () {
            final serie = int.tryParse(_serieCtrl.text.trim()) ?? 3;
            final rep = int.tryParse(_repCtrl.text.trim()) ?? 10;
            final peso = parsePeso(_pesoCtrl.text) ?? 0;

            Navigator.pop(
              context,
              VoceScheda(
                esercizioId: _esercizioScelto.id,
                nomeEsercizio: _esercizioScelto.nome,
                serie: serie > 0 ? serie : 1,
                ripetizioni: rep > 0 ? rep : 1,
                pesoTarget: peso >= 0 ? peso : 0,
                note: _noteCtrl.text.trim(),
              ),
            );
          },
          child: Text(lingua.t('conferma')),
        ),
      ],
    );
  }
}