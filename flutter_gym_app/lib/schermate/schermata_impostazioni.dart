import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../stati/lingua_provider.dart';

class SchermataImpostazioni extends StatelessWidget {
  const SchermataImpostazioni({super.key});

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Sezione Lingua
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
                    onSelectionChanged: (selezione) {
                      lingua.impostaLingua(selezione.first);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Spazio predisposto per funzioni secondarie future (es. Sync Firebase)
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor: colorScheme.secondaryContainer,
              child: Icon(
                Icons.cloud_sync_outlined,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
            title: Text(
              lingua.t('impostazioni_cloud_titolo'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(lingua.t('impostazioni_cloud_sottotitolo')),
            ),
          ),
        ),
      ],
    );
  }
}