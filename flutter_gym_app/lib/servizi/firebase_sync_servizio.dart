import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../modelli/entita_sincronizzabile.dart';
import '../modelli/esercizio.dart';
import '../modelli/registro_allenamento.dart';
import '../modelli/scheda_allenamento.dart';

class ErroreReteSyncException implements Exception {
  final String messaggio;

  const ErroreReteSyncException(this.messaggio);

  @override
  String toString() => 'ErroreReteSyncException: $messaggio';
}

/// Sincronizzazione REST con Firebase Realtime Database tramite package:http.
class FirebaseSyncServizio {
  static const String baseUrl =
      'https://gymapp-cloud-default-rtdb.europe-west1.firebasedatabase.app';
  static const Duration _timeout = Duration(seconds: 12);

  final http.Client _client;

  FirebaseSyncServizio({http.Client? client})
      : _client = client ?? http.Client();

  Uri _uriUtente(String codiceUtente) =>
      Uri.parse('$baseUrl/utenti/$codiceUtente.json');

  /// Scarica il profilo da `/utenti/{codiceUtente}.json`.
  /// Restituisce `null` se il codice non esiste su Firebase.
  Future<Map<String, dynamic>?> scaricaProfiloUtente(
    String codiceUtente,
  ) async {
    try {
      final risposta = await _client.get(_uriUtente(codiceUtente)).timeout(_timeout);
      if (risposta.statusCode < 200 || risposta.statusCode >= 300) {
        throw ErroreReteSyncException('HTTP ${risposta.statusCode}');
      }

      final body = risposta.body.trim();
      if (body.isEmpty || body == 'null') return null;

      final decodificato = jsonDecode(body);
      if (decodificato is Map) {
        return Map<String, dynamic>.from(decodificato);
      }
      throw const ErroreReteSyncException('Formato profilo non valido');
    } on ErroreReteSyncException {
      rethrow;
    } catch (e) {
      throw ErroreReteSyncException(e.toString());
    }
  }

  /// Carica su `/utenti/{codiceUtente}.json` l'intero stato indicizzato per ID.
  Future<void> salvaProfiloCompleto({
    required String codiceUtente,
    required List<Esercizio> esercizi,
    required List<SchedaAllenamento> schede,
    required List<RegistroAllenamento> registri,
    int? creatoIl,
  }) async {
    final payload = {
      'creatoIl': creatoIl ?? DateTime.now().millisecondsSinceEpoch,
      'esercizi': {for (final e in esercizi) e.id: e.toJson()},
      'schede': {for (final s in schede) s.id: s.toJson()},
      'registri': {for (final r in registri) r.id: r.toJson()},
    };

    try {
      final risposta = await _client
          .put(
            _uriUtente(codiceUtente),
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode(payload),
          )
          .timeout(_timeout);

      if (risposta.statusCode < 200 || risposta.statusCode >= 300) {
        throw ErroreReteSyncException('HTTP ${risposta.statusCode}');
      }
    } on ErroreReteSyncException {
      rethrow;
    } catch (e) {
      throw ErroreReteSyncException(e.toString());
    }
  }

  /// Converte un nodo Firebase (Map o List con possibili null) in lista tipizzata.
  static List<T> estraiListaDaNodo<T>(
    dynamic nodo,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (nodo == null) return [];
    final Iterable<dynamic> valori =
        nodo is Map ? nodo.values : (nodo is List ? nodo : const []);
    final List<T> risultato = [];
    for (final item in valori) {
      if (item is Map) {
        risultato.add(fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return risultato;
  }

  /// Unisce liste locali e remote per `id` mantenendo la versione con `ultimaModifica` maggiore.
  static List<T> unisciListe<T extends EntitaSincronizzabile>(
    List<T> locali,
    List<T> remoti,
  ) {
    final mappa = <String, T>{for (final item in locali) item.id: item};
    for (final remoto in remoti) {
      final esistente = mappa[remoto.id];
      if (esistente == null ||
          remoto.ultimaModifica > esistente.ultimaModifica) {
        mappa[remoto.id] = remoto;
      }
    }
    return mappa.values.toList();
  }
}
