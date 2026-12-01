import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../stati/allenamento_provider.dart';
import '../stati/lingua_provider.dart';
import '../widget/ui_helpers.dart';

class SchermataImpostazioni extends StatelessWidget {
  const SchermataImpostazioni({super.key});

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();
    final provider = context.watch<AllenamentoProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final codiceAttivo = provider.codiceUtente ?? '---';
    final testoUltimoSync = provider.ultimoSync != null
        ? formattaDataOra(provider.ultimoSync!.millisecondsSinceEpoch)
        : lingua.t('mai_sincronizzato');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.badge_outlined, color: colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        lingua.t('codice_utente_titolo'),
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  lingua.t('codice_utente_sottotitolo'),
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          codiceAttivo,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                                color: colorScheme.primary,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: lingua.t('copia_codice'),
                        onPressed: () => copiaNegliAppunti(
                          context,
                          codiceAttivo,
                          lingua.t('codice_copiato'),
                        ),
                        icon: const Icon(Icons.copy_rounded),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => const _DialogCambioCodice(),
                    ),
                    icon: const Icon(Icons.swap_horiz_rounded),
                    label: Text(lingua.t('cambia_codice')),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.cloud_sync_outlined,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        lingua.t('sincronizzazione_cloud'),
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${lingua.t('ultimo_aggiornamento')}: $testoUltimoSync',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                if (provider.erroreSync != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    lingua.t(provider.erroreSync!),
                    style: TextStyle(color: colorScheme.error, fontSize: 13),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: provider.inSincronizzazione
                        ? null
                        : () => eseguiSyncConFeedback(context),
                    icon: provider.inSincronizzazione
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded),
                    label: Text(
                      provider.inSincronizzazione
                          ? lingua.t('sincronizzazione_in_corso')
                          : lingua.t('sincronizza_ora'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.language_rounded, color: colorScheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        lingua.t('impostazioni_lingua_titolo'),
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  lingua.t('impostazioni_lingua_sottotitolo'),
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: [
                      ButtonSegment<String>(
                        value: 'it',
                        label: Text('🇮🇹  ${lingua.t('italiano')}'),
                      ),
                      ButtonSegment<String>(
                        value: 'en',
                        label: Text('🇬🇧  ${lingua.t('inglese')}'),
                      ),
                    ],
                    selected: {lingua.codiceLingua},
                    onSelectionChanged: (selezione) =>
                        lingua.impostaLingua(selezione.first),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: SwitchListTile(
            secondary: Icon(
              provider.suonoTimerAttivo
                  ? Icons.volume_up_outlined
                  : Icons.volume_off_outlined,
              color: colorScheme.primary,
            ),
            title: Text(
              lingua.t('impostazioni_suono_timer_titolo'),
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(lingua.t('impostazioni_suono_timer_sub')),
            value: provider.suonoTimerAttivo,
            onChanged: provider.impostaSuonoTimer,
          ),
        ),
      ],
    );
  }
}

class _DialogCambioCodice extends StatefulWidget {
  const _DialogCambioCodice();

  @override
  State<_DialogCambioCodice> createState() => _DialogCambioCodiceState();
}

class _DialogCambioCodiceState extends State<_DialogCambioCodice> {
  final _controller = TextEditingController();
  String? _errore;
  bool _inVerifica = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _conferma(LinguaProvider lingua) async {
    if (_inVerifica) return;
    setState(() {
      _inVerifica = true;
      _errore = null;
    });

    final chiaveErrore = await context
        .read<AllenamentoProvider>()
        .verificaECollegaCodice(_controller.text);

    if (!mounted) return;
    if (chiaveErrore == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _inVerifica = false;
        _errore = lingua.t(chiaveErrore);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();

    return AlertDialog(
      title: Text(lingua.t('cambia_codice')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lingua.t('cambia_codice_avviso')),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            enabled: !_inVerifica,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: lingua.t('inserisci_vecchio_codice'),
              hintText: 'FIT-A1B2C3',
              errorText: _errore,
            ),
            onChanged: (_) {
              if (_errore != null) setState(() => _errore = null);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _inVerifica ? null : () => Navigator.pop(context),
          child: Text(lingua.t('annulla')),
        ),
        FilledButton(
          onPressed: _inVerifica ? null : () => _conferma(lingua),
          child: _inVerifica
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(lingua.t('conferma')),
        ),
      ],
    );
  }
}
