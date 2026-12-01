import 'dart:math';
import 'package:flutter/foundation.dart';
import '../modelli/esercizio.dart';
import '../modelli/registro_allenamento.dart';
import '../modelli/scheda_allenamento.dart';
import '../servizi/memoria_locale_servizio.dart';

class AllenamentoProvider extends ChangeNotifier {
  final MemoriaLocaleServizio _memoria;

  AllenamentoProvider(this._memoria);

  List<Esercizio> _esercizi = [];
  List<SchedaAllenamento> _schede = [];
  List<RegistroAllenamento> _registri = [];
  bool _inCaricamento = true;
  String? _codiceUtente;
  bool _suonoTimerAttivo = true;

  String? get codiceUtente => _codiceUtente;
  bool get haCodiceUtente => _codiceUtente != null && _codiceUtente!.isNotEmpty;
  bool get inCaricamento => _inCaricamento;
  bool get suonoTimerAttivo => _suonoTimerAttivo;

  List<Esercizio> get esercizi =>
      _esercizi.where((e) => !e.eliminato).toList();

  List<SchedaAllenamento> get schede =>
      _schede.where((s) => !s.eliminato).toList();

  List<RegistroAllenamento> get registri =>
      _registri.where((r) => !r.eliminato).toList();

  Future<void> inizializza() async {
    _inCaricamento = true;
    notifyListeners();

    _esercizi = await _memoria.caricaEsercizi();
    if (_esercizi.isEmpty) {
      _esercizi = List<Esercizio>.from(Esercizio.eserciziPredefiniti);
      await _memoria.salvaEsercizi(_esercizi);
    } else {
      bool modificato = false;
      _esercizi = _esercizi.map((e) {
        if (e.categoria == 'Busto') {
          modificato = true;
          return e.copyWith(categoria: 'Petto');
        }
        if (e.id == 'def_plank' && !e.aTempo) {
          modificato = true;
          return e.copyWith(aTempo: true);
        }
        return e;
      }).toList();
      if (modificato) {
        await _memoria.salvaEsercizi(_esercizi);
      }
    }

    _schede = await _memoria.caricaSchede();
    _registri = await _memoria.caricaRegistri();
    _ordinaRegistri();
    _codiceUtente = await _memoria.caricaCodiceUtente();
    _suonoTimerAttivo = await _memoria.caricaSuonoTimer();

    _inCaricamento = false;
    notifyListeners();
  }

  Future<void> impostaSuonoTimer(bool attivo) async {
    if (_suonoTimerAttivo == attivo) return;
    _suonoTimerAttivo = attivo;
    notifyListeners();
    await _memoria.salvaSuonoTimer(attivo);
  }

  void _ordinaRegistri() {
    _registri.sort((a, b) => b.dataInizio.compareTo(a.dataInizio));
  }

  // ===========================================================================
  // ESERCIZI
  // ===========================================================================

  Future<void> aggiungiEsercizio({
    required String nome,
    required String categoria,
    bool aTempo = false,
  }) async {
    final adesso = DateTime.now().millisecondsSinceEpoch;
    _esercizi.add(
      Esercizio(
        id: 'es_$adesso',
        ultimaModifica: adesso,
        nome: nome.trim(),
        categoria: categoria,
        aTempo: aTempo,
      ),
    );
    await _memoria.salvaEsercizi(_esercizi);
    notifyListeners();
  }

  Future<void> eliminaEsercizio(String id) async {
    final indice = _esercizi.indexWhere((e) => e.id == id);
    if (indice == -1) return;

    _esercizi[indice] = _esercizi[indice].copyWith(
      eliminato: true,
      ultimaModifica: DateTime.now().millisecondsSinceEpoch,
      sincronizzato: false,
    );
    await _memoria.salvaEsercizi(_esercizi);
    notifyListeners();
  }

  bool isEsercizioATempo(String esercizioId) {
    final indice = _esercizi.indexWhere((e) => e.id == esercizioId);
    return indice != -1 && _esercizi[indice].aTempo;
  }

  // ===========================================================================
  // SCHEDE ALLENAMENTO
  // ===========================================================================

  Future<void> salvaScheda({
    String? idEsistente,
    required String nome,
    required List<VoceScheda> voci,
  }) async {
    final adesso = DateTime.now().millisecondsSinceEpoch;

    if (idEsistente == null) {
      _schede.add(
        SchedaAllenamento(
          id: 'sch_$adesso',
          ultimaModifica: adesso,
          nome: nome.trim(),
          voci: voci,
        ),
      );
    } else {
      final indice = _schede.indexWhere((s) => s.id == idEsistente);
      if (indice != -1) {
        _schede[indice] = _schede[indice].copyWith(
          nome: nome.trim(),
          voci: voci,
          ultimaModifica: adesso,
          sincronizzato: false,
        );
      }
    }

    await _memoria.salvaSchede(_schede);
    notifyListeners();
  }

  Future<void> eliminaScheda(String id) async {
    final indice = _schede.indexWhere((s) => s.id == id);
    if (indice == -1) return;

    _schede[indice] = _schede[indice].copyWith(
      eliminato: true,
      ultimaModifica: DateTime.now().millisecondsSinceEpoch,
      sincronizzato: false,
    );
    await _memoria.salvaSchede(_schede);
    notifyListeners();
  }

  // ===========================================================================
  // REGISTRI ALLENAMENTO E STORICO
  // ===========================================================================

  Future<RegistroAllenamento> _creaRegistro({
    required String titolo,
    String? schedaOrigineId,
    required List<EsercizioSvolto> esercizi,
  }) async {
    final adesso = DateTime.now().millisecondsSinceEpoch;
    final nuovo = RegistroAllenamento(
      id: 'log_$adesso',
      ultimaModifica: adesso,
      titolo: titolo,
      schedaOrigineId: schedaOrigineId,
      dataInizio: adesso,
      esercizi: esercizi,
    );
    _registri.insert(0, nuovo);
    await _memoria.salvaRegistri(_registri);
    notifyListeners();
    return nuovo;
  }

  Future<RegistroAllenamento> avviaAllenamentoDaScheda(
    SchedaAllenamento scheda,
  ) {
    final eserciziIniziali = scheda.voci.map((voce) {
      return EsercizioSvolto(
        esercizioId: voce.esercizioId,
        nomeEsercizio: voce.nomeEsercizio,
        note: voce.note,
        serie: List.generate(
          voce.serie,
          (_) => SerieSvolta(
            ripetizioni: voce.ripetizioni,
            peso: voce.pesoTarget,
          ),
        ),
      );
    }).toList();

    return _creaRegistro(
      titolo: scheda.nome,
      schedaOrigineId: scheda.id,
      esercizi: eserciziIniziali,
    );
  }

  Future<RegistroAllenamento> avviaAllenamentoLibero({
    String titolo = 'Allenamento libero',
  }) {
    return _creaRegistro(titolo: titolo, esercizi: []);
  }

  Future<void> aggiornaRegistro(RegistroAllenamento registroAggiornato) async {
    final indice = _registri.indexWhere((r) => r.id == registroAggiornato.id);
    if (indice == -1) return;

    _registri[indice] = registroAggiornato.copyWith(
      ultimaModifica: DateTime.now().millisecondsSinceEpoch,
      sincronizzato: false,
    );
    await _memoria.salvaRegistri(_registri);
    notifyListeners();
  }

  Future<void> eliminaRegistro(String id) async {
    final indice = _registri.indexWhere((r) => r.id == id);
    if (indice == -1) return;

    _registri[indice] = _registri[indice].copyWith(
      eliminato: true,
      ultimaModifica: DateTime.now().millisecondsSinceEpoch,
      sincronizzato: false,
    );
    await _memoria.salvaRegistri(_registri);
    notifyListeners();
  }

  /// Restituisce peso e ripetizioni svolti l'ultima volta per questo esercizio.
  SerieSvolta? suggerimentoPrecedente({
    required String esercizioId,
    required int indiceSerie,
    String? escludiRegistroId,
  }) {
    for (final registro in _registri) {
      if (registro.eliminato || registro.id == escludiRegistroId) continue;

      for (final esercizio in registro.esercizi) {
        if (esercizio.esercizioId != esercizioId || esercizio.serie.isEmpty) {
          continue;
        }
        final serieValide = esercizio.serie
            .where((s) => s.completata || s.peso > 0 || s.ripetizioni > 0)
            .toList();
        if (serieValide.isEmpty) continue;

        return indiceSerie < serieValide.length
            ? serieValide[indiceSerie]
            : serieValide.last;
      }
    }
    return null;
  }

  // ===========================================================================
  // CODICE UTENTE FIT-XXXXXX
  // ===========================================================================

  static String generaNuovoCodiceFit() {
    const caratteri = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    final suffisso = List.generate(
      6,
      (_) => caratteri[random.nextInt(caratteri.length)],
    ).join();
    return 'FIT-$suffisso';
  }

  static String? normalizzaCodiceFit(String input) {
    final pulito = input.trim().toUpperCase().replaceAll(' ', '');
    final completo = pulito.startsWith('FIT-') ? pulito : 'FIT-$pulito';
    return RegExp(r'^FIT-[A-Z0-9]{6}$').hasMatch(completo) ? completo : null;
  }

  Future<void> impostaCodiceUtente(String codice) async {
    final normalizzato = normalizzaCodiceFit(codice);
    if (normalizzato == null) return;

    _codiceUtente = normalizzato;
    await _memoria.salvaCodiceUtente(normalizzato);
    notifyListeners();
  }

  Future<String?> verificaECollegaCodice(String input) async {
    final normalizzato = normalizzaCodiceFit(input);
    if (normalizzato == null) {
      return 'errore_codice_non_valido';
    }
    await impostaCodiceUtente(normalizzato);
    return null;
  }
}
