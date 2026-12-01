import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../stati/allenamento_provider.dart';
import '../stati/lingua_provider.dart';
import '../widget/ui_helpers.dart';

class SchermataBenvenuto extends StatefulWidget {
  const SchermataBenvenuto({super.key});

  @override
  State<SchermataBenvenuto> createState() => _SchermataBenvenutoState();
}

class _SchermataBenvenutoState extends State<SchermataBenvenuto> {
  // Su WebApp (kIsWeb == true) l'utente può accedere solo con un codice esistente
  bool _isNuovoUtente = !kIsWeb;
  bool _inVerifica = false;
  late String _codiceGenerato = AllenamentoProvider.generaNuovoCodiceFit();
  final TextEditingController _codiceEsistenteCtrl = TextEditingController();
  String? _erroreInput;
  String? _erroreNuovoUtente;

  @override
  void dispose() {
    _codiceEsistenteCtrl.dispose();
    super.dispose();
  }

  Future<void> _confermaNuovoUtente(LinguaProvider lingua) async {
    if (kIsWeb || _inVerifica) return;
    setState(() {
      _inVerifica = true;
      _erroreNuovoUtente = null;
    });

    final chiaveErrore = await context
        .read<AllenamentoProvider>()
        .registraNuovoCodiceUtente(_codiceGenerato);

    if (!mounted) return;
    setState(() {
      _inVerifica = false;
      _erroreNuovoUtente =
          chiaveErrore != null ? lingua.t(chiaveErrore) : null;
    });
  }

  Future<void> _confermaCodiceEsistente(LinguaProvider lingua) async {
    if (_inVerifica) return;
    setState(() {
      _inVerifica = true;
      _erroreInput = null;
    });

    final chiaveErrore = await context
        .read<AllenamentoProvider>()
        .verificaECollegaCodice(_codiceEsistenteCtrl.text);

    if (!mounted) return;
    setState(() {
      _inVerifica = false;
      _erroreInput = chiaveErrore != null ? lingua.t(chiaveErrore) : null;
    });
  }

  Widget _buildCardNuovoUtente(
    BuildContext context,
    LinguaProvider lingua,
    ColorScheme colorScheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          lingua.t('tuo_codice_univoco'),
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.primary.withValues(alpha: 0.4),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: SelectableText(
                  _codiceGenerato,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        color: colorScheme.primary,
                      ),
                ),
              ),
              IconButton(
                tooltip: lingua.t('rigenera_codice'),
                onPressed: _inVerifica
                    ? null
                    : () => setState(
                          () => _codiceGenerato =
                              AllenamentoProvider.generaNuovoCodiceFit(),
                        ),
                icon: const Icon(Icons.refresh_rounded),
              ),
              IconButton(
                tooltip: lingua.t('copia_codice'),
                onPressed: () => copiaNegliAppunti(
                  context,
                  _codiceGenerato,
                  lingua.t('codice_copiato'),
                ),
                icon: const Icon(Icons.copy_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          lingua.t('spiegazione_nuovo_codice'),
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
        if (_erroreNuovoUtente != null) ...[
          const SizedBox(height: 12),
          Text(
            _erroreNuovoUtente!,
            style: TextStyle(color: colorScheme.error, fontSize: 13),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _inVerifica ? null : () => _confermaNuovoUtente(lingua),
          icon: _inVerifica
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.arrow_forward_rounded),
          label: Text(
            _inVerifica
                ? lingua.t('creazione_profilo_in_corso')
                : lingua.t('inizia_nuovo_utente'),
          ),
        ),
      ],
    );
  }

  Widget _buildCardCodiceEsistente(
    BuildContext context,
    LinguaProvider lingua,
    ColorScheme colorScheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _codiceEsistenteCtrl,
          enabled: !_inVerifica,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: lingua.t('inserisci_vecchio_codice'),
            hintText: 'FIT-A1B2C3',
            prefixIcon: const Icon(Icons.tag_rounded),
            errorText: _erroreInput,
          ),
          onChanged: (_) {
            if (_erroreInput != null) {
              setState(() => _erroreInput = null);
            }
          },
        ),
        const SizedBox(height: 12),
        Text(
          lingua.t('spiegazione_vecchio_codice'),
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _inVerifica ? null : () => _confermaCodiceEsistente(lingua),
          icon: _inVerifica
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.cloud_download_outlined),
          label: Text(
            _inVerifica
                ? lingua.t('verifica_codice_in_corso')
                : lingua.t('recupera_e_inizia'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                      ),
                      segments: const [
                        ButtonSegment(value: 'it', label: Text('IT')),
                        ButtonSegment(value: 'en', label: Text('EN')),
                      ],
                      selected: {lingua.codiceLingua},
                      onSelectionChanged: (scelta) =>
                          lingua.impostaLingua(scelta.first),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: CircleAvatar(
                      radius: 34,
                      backgroundColor: colorScheme.primaryContainer,
                      child: Icon(
                        Icons.fitness_center_rounded,
                        size: 34,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'GymApp',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lingua.t('benvenuto_sottotitolo'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 28),
                  if (!kIsWeb) ...[
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment<bool>(
                          value: true,
                          icon: const Icon(Icons.person_add_alt_1_rounded),
                          label: Text(lingua.t('nuovo_utente')),
                        ),
                        ButtonSegment<bool>(
                          value: false,
                          icon: const Icon(Icons.key_rounded),
                          label: Text(lingua.t('ho_gia_codice')),
                        ),
                      ],
                      selected: {_isNuovoUtente},
                      onSelectionChanged: _inVerifica
                          ? null
                          : (scelta) => setState(() {
                                _isNuovoUtente = scelta.first;
                                _erroreInput = null;
                                _erroreNuovoUtente = null;
                              }),
                    ),
                    const SizedBox(height: 20),
                  ] else
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer
                            .withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.smartphone_rounded,
                            color: colorScheme.onSecondaryContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              lingua.t('web_solo_codice_avviso'),
                              style: TextStyle(
                                fontSize: 13,
                                color: colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: (!kIsWeb && _isNuovoUtente)
                          ? _buildCardNuovoUtente(context, lingua, colorScheme)
                          : _buildCardCodiceEsistente(
                              context,
                              lingua,
                              colorScheme,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
