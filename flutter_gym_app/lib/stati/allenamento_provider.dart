import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../modelli/esercizio.dart';
import '../modelli/registro_allenamento.dart';
import '../modelli/scheda_allenamento.dart';
import '../servizi/firebase_sync_servizio.dart';
import '../servizi/memoria_locale_servizio.dart';

class AllenamentoProvider extends ChangeNotifier {
  final MemoriaLocaleServizio _memoria;
  final FirebaseSyncServizio _sync;

  AllenamentoProvider(this._memoria, [FirebaseSyncServizio? sync])
      : _sync = sync ?? FirebaseSyncServizio();

  List<Esercizio> _esercizi = [];
  List<SchedaAllenamento> _schede = [];
  List<RegistroAllenamento> _registri = [];
  bool _inCaricamento = true;
  bool _inSincronizzazione = false;
  DateTime? _ultimoSync;
  String? _erroreSync;
  int? _creatoIlProfilo;
  String? _codiceUtente;
  bool _suonoTimerAttivo = true;
  bool _disposed = false;

  String? get codiceUtente => _codiceUtente;
  bool get haCodiceUtente => _codiceUtente != null && _codiceUtente!.isNotEmpty;
  bool get inCaricamento => _inCaricamento;
  bool get inSincronizzazione => _inSincronizzazione;
  DateTime? get ultimoSync => _ultimoSync;
  String? get erroreSync => _erroreSync;
  bool get suonoTimerAttivo => _suonoTimerAttivo;

  List<Esercizio> get esercizi =>
      _esercizi.where((e) => !e.eliminato).toList();

  List<SchedaAllenamento> get schede =>
      _schede.where((s) => !s.eliminato).toList();

  List<RegistroAllenamento> get registri =>
      _registri.where((r) => !r.eliminato).toList();

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notificaSeAttivo() {
    if (!_disposed) notifyListeners();
  }

  Future<void> inizializza() async {
    _inCaricamento = true;
    _notificaSeAttivo();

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
    _notificaSeAttivo();

    if (haCodiceUtente) {
      unawaited(sincronizzaOra(silenziosa: true));
    }
  }

  Future<void> impostaSuonoTimer(bool attivo) async {
    if (_suonoTimerAttivo == attivo) return;
    _suonoTimerAttivo = attivo;
    _notificaSeAttivo();
    await _memoria.salvaSuonoTimer(attivo);
  }

  void _ordinaRegistri() {
    _registri.sort((a, b) => b.dataInizio.compareTo(a.dataInizio));
  }

  Future<void> _salvaTuttoInLocale() async {
    await _memoria.salvaEsercizi(_esercizi);
    await _memoria.salvaSchede(_schede);
    await _memoria.salvaRegistri(_registri);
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
    _notificaSeAttivo();
    unawaited(sincronizzaOra(silenziosa: true));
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
    _notificaSeAttivo();
    unawaited(sincronizzaOra(silenziosa: true));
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
    _notificaSeAttivo();
    unawaited(sincronizzaOra(silenziosa: true));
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
    _notificaSeAttivo();
    unawaited(sincronizzaOra(silenziosa: true));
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
    _notificaSeAttivo();
    unawaited(sincronizzaOra(silenziosa: true));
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
    _notificaSeAttivo();
    unawaited(sincronizzaOra(silenziosa: true));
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
    _notificaSeAttivo();
    unawaited(sincronizzaOra(silenziosa: true));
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
  // CODICE UTENTE FIT-XXXXXX E SINCRONIZZAZIONE CLOUD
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

  /// Registra un nuovo profilo su Firebase (solo Mobile) e salva il codice in locale.
  Future<String?> registraNuovoCodiceUtente(String codice) async {
    final normalizzato = normalizzaCodiceFit(codice);
    if (normalizzato == null) return 'errore_codice_non_valido';

    _inSincronizzazione = true;
    _erroreSync = null;
    _notificaSeAttivo();

    try {
      final adesso = DateTime.now().millisecondsSinceEpoch;
      final eserciziSync =
          _esercizi.map((e) => e.copyWith(sincronizzato: true)).toList();
      final schedeSync =
          _schede.map((s) => s.copyWith(sincronizzato: true)).toList();
      final registriSync =
          _registri.map((r) => r.copyWith(sincronizzato: true)).toList();

      await _sync.salvaProfiloCompleto(
        codiceUtente: normalizzato,
        esercizi: eserciziSync,
        schede: schedeSync,
        registri: registriSync,
        creatoIl: adesso,
      );

      _esercizi = eserciziSync;
      _schede = schedeSync;
      _registri = registriSync;
      _creatoIlProfilo = adesso;
      _codiceUtente = normalizzato;
      _ultimoSync = DateTime.now();

      await _salvaTuttoInLocale();
      await _memoria.salvaCodiceUtente(normalizzato);
      return null;
    } on ErroreReteSyncException {
      _erroreSync = 'errore_rete_sync';
      return 'errore_rete_sync';
    } finally {
      _inSincronizzazione = false;
      _notificaSeAttivo();
    }
  }

  /// Verifica che il codice esista su Firebase e sostituisce i dati locali.
  Future<String?> verificaECollegaCodice(String input) async {
    final normalizzato = normalizzaCodiceFit(input);
    if (normalizzato == null) return 'errore_codice_non_valido';

    _inSincronizzazione = true;
    _erroreSync = null;
    _notificaSeAttivo();

    try {
      final profilo = await _sync.scaricaProfiloUtente(normalizzato);
      if (profilo == null) {
        return 'errore_codice_non_trovato';
      }

      var eserciziRemoti = FirebaseSyncServizio.estraiListaDaNodo(
        profilo['esercizi'],
        Esercizio.fromJson,
      ).map((e) => e.copyWith(sincronizzato: true)).toList();

      if (eserciziRemoti.isEmpty) {
        eserciziRemoti = List<Esercizio>.from(Esercizio.eserciziPredefiniti);
      }

      final schedeRemote = FirebaseSyncServizio.estraiListaDaNodo(
        profilo['schede'],
        SchedaAllenamento.fromJson,
      ).map((s) => s.copyWith(sincronizzato: true)).toList();

      final registriRemoti = FirebaseSyncServizio.estraiListaDaNodo(
        profilo['registri'],
        RegistroAllenamento.fromJson,
      ).map((r) => r.copyWith(sincronizzato: true)).toList();

      _esercizi = eserciziRemoti;
      _schede = schedeRemote;
      _registri = registriRemoti;
      _ordinaRegistri();
      _creatoIlProfilo = (profilo['creatoIl'] as num?)?.toInt();
      _codiceUtente = normalizzato;
      _ultimoSync = DateTime.now();

      await _salvaTuttoInLocale();
      await _memoria.salvaCodiceUtente(normalizzato);
      return null;
    } on ErroreReteSyncException {
      _erroreSync = 'errore_rete_sync';
      return 'errore_rete_sync';
    } finally {
      _inSincronizzazione = false;
      _notificaSeAttivo();
    }
  }

  /// Sincronizzazione bidirezionale con merge basato su `ultimaModifica`.
  Future<bool> sincronizzaOra({bool silenziosa = false}) async {
    if (!haCodiceUtente || _inSincronizzazione) return false;

    _inSincronizzazione = true;
    if (!silenziosa) _erroreSync = null;
    _notificaSeAttivo();

    try {
      final codice = _codiceUtente!;
      final profiloRemoto = await _sync.scaricaProfiloUtente(codice);

      if (profiloRemoto == null) {
        final eserciziSync =
            _esercizi.map((e) => e.copyWith(sincronizzato: true)).toList();
        final schedeSync =
            _schede.map((s) => s.copyWith(sincronizzato: true)).toList();
        final registriSync =
            _registri.map((r) => r.copyWith(sincronizzato: true)).toList();

        await _sync.salvaProfiloCompleto(
          codiceUtente: codice,
          esercizi: eserciziSync,
          schede: schedeSync,
          registri: registriSync,
          creatoIl: _creatoIlProfilo,
        );

        _esercizi = eserciziSync;
        _schede = schedeSync;
        _registri = registriSync;
      } else {
        final eserciziRemoti = FirebaseSyncServizio.estraiListaDaNodo(
          profiloRemoto['esercizi'],
          Esercizio.fromJson,
        );
        final schedeRemote = FirebaseSyncServizio.estraiListaDaNodo(
          profiloRemoto['schede'],
          SchedaAllenamento.fromJson,
        );
        final registriRemoti = FirebaseSyncServizio.estraiListaDaNodo(
          profiloRemoto['registri'],
          RegistroAllenamento.fromJson,
        );

        final eserciziUniti = FirebaseSyncServizio.unisciListe(
          _esercizi,
          eserciziRemoti,
        ).map((e) => e.copyWith(sincronizzato: true)).toList();

        final schedeUnite = FirebaseSyncServizio.unisciListe(
          _schede,
          schedeRemote,
        ).map((s) => s.copyWith(sincronizzato: true)).toList();

        final registriUniti = FirebaseSyncServizio.unisciListe(
          _registri,
          registriRemoti,
        ).map((r) => r.copyWith(sincronizzato: true)).toList();

        _creatoIlProfilo =
            (profiloRemoto['creatoIl'] as num?)?.toInt() ?? _creatoIlProfilo;

        await _sync.salvaProfiloCompleto(
          codiceUtente: codice,
          esercizi: eserciziUniti,
          schede: schedeUnite,
          registri: registriUniti,
          creatoIl: _creatoIlProfilo,
        );

        _esercizi = eserciziUniti;
        _schede = schedeUnite;
        _registri = registriUniti;
        _ordinaRegistri();
      }

      await _salvaTuttoInLocale();
      _ultimoSync = DateTime.now();
      _erroreSync = null;
      return true;
    } on ErroreReteSyncException {
      _erroreSync = 'errore_rete_sync';
      return false;
    } finally {
      _inSincronizzazione = false;
      _notificaSeAttivo();
    }
  }
}
