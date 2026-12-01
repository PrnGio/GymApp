import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../modelli/esercizio.dart';
import '../modelli/registro_allenamento.dart';
import '../modelli/scheda_allenamento.dart';

/// Gestisce la persistenza locale su SharedPreferences in formato JSON.
class MemoriaLocaleServizio {
  static const String _chiaveEsercizi = 'gymapp_esercizi_v1';
  static const String _chiaveSchede = 'gymapp_schede_v1';
  static const String _chiaveRegistri = 'gymapp_registri_v1';
  static const String _chiaveCodiceUtente = 'codice_utente_fit_v1';
  static const String _chiaveSuonoTimer = 'suono_timer_fit_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _istanza async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<List<T>> _caricaLista<T>(
    String chiave,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final prefs = await _istanza;
    final raw = prefs.getString(chiave);
    if (raw == null || raw.isEmpty) return [];
    final lista = jsonDecode(raw) as List<dynamic>;
    return lista.map((e) => fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> _salvaLista<T>(
    String chiave,
    List<T> elementi,
    Map<String, dynamic> Function(T) toJson,
  ) async {
    final prefs = await _istanza;
    await prefs.setString(
      chiave,
      jsonEncode(elementi.map(toJson).toList()),
    );
  }

  Future<List<Esercizio>> caricaEsercizi() =>
      _caricaLista(_chiaveEsercizi, Esercizio.fromJson);

  Future<void> salvaEsercizi(List<Esercizio> esercizi) =>
      _salvaLista(_chiaveEsercizi, esercizi, (e) => e.toJson());

  Future<List<SchedaAllenamento>> caricaSchede() =>
      _caricaLista(_chiaveSchede, SchedaAllenamento.fromJson);

  Future<void> salvaSchede(List<SchedaAllenamento> schede) =>
      _salvaLista(_chiaveSchede, schede, (s) => s.toJson());

  Future<List<RegistroAllenamento>> caricaRegistri() =>
      _caricaLista(_chiaveRegistri, RegistroAllenamento.fromJson);

  Future<void> salvaRegistri(List<RegistroAllenamento> registri) =>
      _salvaLista(_chiaveRegistri, registri, (r) => r.toJson());

  Future<String?> caricaCodiceUtente() async {
    final prefs = await _istanza;
    return prefs.getString(_chiaveCodiceUtente);
  }

  Future<void> salvaCodiceUtente(String codice) async {
    final prefs = await _istanza;
    await prefs.setString(_chiaveCodiceUtente, codice);
  }

  Future<bool> caricaSuonoTimer() async {
    final prefs = await _istanza;
    return prefs.getBool(_chiaveSuonoTimer) ?? true;
  }

  Future<void> salvaSuonoTimer(bool attivo) async {
    final prefs = await _istanza;
    await prefs.setBool(_chiaveSuonoTimer, attivo);
  }
}
