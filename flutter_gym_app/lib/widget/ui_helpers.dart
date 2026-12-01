import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../stati/allenamento_provider.dart';
import '../stati/lingua_provider.dart';

String formattaPeso(double peso) =>
    peso % 1 == 0 ? peso.toInt().toString() : peso.toString();

double? parsePeso(String input) =>
    double.tryParse(input.trim().replaceAll(',', '.'));

String formattaDataOra(int timestampMs) {
  final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs);
  final giorno = dt.day.toString().padLeft(2, '0');
  final mese = dt.month.toString().padLeft(2, '0');
  final ora = dt.hour.toString().padLeft(2, '0');
  final min = dt.minute.toString().padLeft(2, '0');
  return '$giorno/$mese/${dt.year} • $ora:$min';
}

Future<void> copiaNegliAppunti(
  BuildContext context,
  String testo,
  String messaggioConferma,
) async {
  await Clipboard.setData(ClipboardData(text: testo));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(messaggioConferma)),
    );
  }
}

Future<bool> mostraConfermaEliminazione(
  BuildContext context, {
  required String titolo,
  required String messaggio,
}) async {
  final lingua = context.read<LinguaProvider>();
  final risultato = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(titolo),
      content: Text(messaggio),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(lingua.t('annulla')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(lingua.t('elimina')),
        ),
      ],
    ),
  );
  return risultato ?? false;
}

Future<void> eseguiSyncConFeedback(BuildContext context) async {
  final provider = context.read<AllenamentoProvider>();
  final lingua = context.read<LinguaProvider>();
  final ok = await provider.sincronizzaOra();
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        ok
            ? lingua.t('sync_completata')
            : lingua.t(provider.erroreSync ?? 'errore_rete_sync'),
      ),
    ),
  );
}
