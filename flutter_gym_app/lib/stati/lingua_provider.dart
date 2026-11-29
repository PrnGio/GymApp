// Questo provider salva la lingua scelta in SharedPreferences (it o en), traduce tutta l'interfaccia in tempo reale
// e converte anche i nomi delle categorie e degli esercizi predefiniti mantenendo invariati gli ID interni.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../modelli/esercizio.dart';

class LinguaProvider extends ChangeNotifier {
  static const String _chiavePreferenza = 'lingua_app_v1';

  String _codiceLingua = 'it';

  String get codiceLingua => _codiceLingua;
  bool get isInglese => _codiceLingua == 'en';

  Future<void> inizializza() async {
    final prefs = await SharedPreferences.getInstance();
    final salvata = prefs.getString(_chiavePreferenza);
    if (salvata == 'it' || salvata == 'en') {
      _codiceLingua = salvata!;
      notifyListeners();
    }
  }

  Future<void> impostaLingua(String nuovoCodice) async {
    if (nuovoCodice != 'it' && nuovoCodice != 'en') return;
    if (_codiceLingua == nuovoCodice) return;

    _codiceLingua = nuovoCodice;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chiavePreferenza, nuovoCodice);
  }

  String t(String chiave) {
    return _testi[_codiceLingua]?[chiave] ?? _testi['it']?[chiave] ?? chiave;
  }

  String traduciCategoria(String categoriaInterna) {
    if (!isInglese) return categoriaInterna;
    return _categorieEn[categoriaInterna] ?? categoriaInterna;
  }

  String nomeEsercizio(Esercizio esercizio) {
    if (!isInglese) return esercizio.nome;
    return _eserciziPredefinitiEn[esercizio.id] ?? esercizio.nome;
  }

  String nomeEsercizioDaId(String esercizioId, String nomeFallback) {
    if (!isInglese) return nomeFallback;
    return _eserciziPredefinitiEn[esercizioId] ?? nomeFallback;
  }

  static const Map<String, String> _categorieEn = {
    'Tutte': 'All',
    'Petto': 'Chest',
    'Schiena': 'Back',
    'Gambe': 'Legs',
    'Spalle': 'Shoulders',
    'Braccia': 'Arms',
    'Addome': 'Core',
  };

  static const Map<String, String> _eserciziPredefinitiEn = {
    'def_panca_piana': 'Barbell Bench Press',
    'def_spinte_manubri': 'Incline Dumbbell Press',
    'def_croci_cavi': 'Cable Flyes',
    'def_lat_machine': 'Lat Pulldown',
    'def_rematore_bilanciere': 'Barbell Row',
    'def_pulley': 'Seated Cable Row',
    'def_squat': 'Barbell Squat',
    'def_leg_press': 'Leg Press',
    'def_leg_curl': 'Leg Curl',
    'def_military_press': 'Overhead Press',
    'def_alzate_laterali': 'Lateral Raises',
    'def_curl_bilanciere': 'Barbell Curl',
    'def_pushdown_cavi': 'Tricep Cable Pushdown',
    'def_plank': 'Plank',
    'def_crunch': 'Crunches',
  };

  static const Map<String, Map<String, String>> _testi = {
    'it': {
      'tab_esercizi': 'Esercizi',
      'tab_schede': 'Schede',
      'tab_registro': 'Registro',
      'tab_impostazioni': 'Impostazioni',
      'impostazioni_lingua_titolo': 'Lingua applicazione',
      'impostazioni_lingua_sottotitolo': 'Scegli la lingua dell\'interfaccia',
      'italiano': 'Italiano',
      'inglese': 'Inglese',
      'impostazioni_cloud_titolo': 'Sincronizzazione Cloud (In arrivo)',
      'impostazioni_cloud_sottotitolo':
          'Qui troverai il tuo codice univoco FIT-XXXXXX per sincronizzare i dati tra telefono e web.',
      'nuovo_esercizio': 'Nuovo esercizio',
      'nuovo_esercizio_titolo': 'Nuovo Esercizio',
      'nome_esercizio': 'Nome esercizio',
      'hint_nome_esercizio': 'Es. Hip Thrust bilanciere',
      'categoria': 'Categoria',
      'esercizio_a_tempo': 'Esercizio a tempo',
      'esercizio_a_tempo_sub': 'Misura i secondi invece delle ripetizioni',
      'a_tempo_badge': 'A tempo',
      'annulla': 'Annulla',
      'salva': 'Salva',
      'chiudi': 'Chiudi',
      'conferma': 'Conferma',
      'elimina': 'Elimina',
      'elimina_esercizio': 'Elimina esercizio',
      'nessun_esercizio_categoria': 'Nessun esercizio in questa categoria.',
      'nessuna_scheda': 'Nessuna scheda salvata',
      'nessuna_scheda_sub':
          'Crea la tua prima scheda di allenamento con serie, ripetizioni, peso e note.',
      'nuova_scheda': 'Nuova scheda',
      'modifica_scheda': 'Modifica Scheda',
      'nuova_scheda_titolo': 'Nuova Scheda',
      'nome_scheda': 'Nome scheda',
      'hint_nome_scheda': 'Es. Scheda A — Spinta',
      'aggiungi_esercizio': 'Aggiungi esercizio',
      'modifica_esercizio': 'Modifica Esercizio',
      'esercizio': 'Esercizio',
      'serie': 'Serie',
      'ripetizioni': 'Ripetizioni',
      'secondi': 'Secondi',
      'secondi_unita': 'Secondi (s)',
      'peso_target_opz': 'Peso target (kg) — opzionale',
      'hint_peso': 'Es. 60 o 12.5',
      'note_opz': 'Note — opzionali',
      'hint_note': 'Es. Recupero 90s, fermo al petto',
      'note_prefisso': 'Note',
      'err_nome_scheda': 'Inserisci un nome per la scheda.',
      'err_almeno_un_esercizio': 'Aggiungi almeno un esercizio alla scheda.',
      'nessun_esercizio_scheda':
          'Nessun esercizio inserito.\nPremi "Aggiungi esercizio" per comporre la scheda.',
      'rimuovi_dalla_scheda': 'Rimuovi dalla scheda',
      'elimina_scheda_titolo': 'Elimina scheda',
      'elimina_scheda_domanda': 'Vuoi eliminare questa scheda?',
      'modifica': 'Modifica',
      'avvia_allenamento': 'Avvia allenamento',
      'scegli_esercizio': 'Scegli esercizio',
      'avvio_rapido': 'Avvio rapido',
      'avvio_rapido_sub':
          'Scegli una scheda salvata oppure registra esercizi singoli al volo.',
      'avvia_da_scheda': 'Avvia da scheda',
      'sessione_libera': 'Sessione libera',
      'nessuna_scheda_snackbar':
          'Non hai ancora schede salvate. Creane una nel tab Schede oppure avvia una sessione libera!',
      'storico_allenamenti': 'Storico allenamenti',
      'nessun_allenamento':
          'Nessun allenamento registrato.\nAvvia la tua prima sessione qui sopra!',
      'in_corso': 'In corso',
      'elimina_allenamento_titolo': 'Elimina allenamento',
      'elimina_allenamento_domanda':
          'Vuoi eliminare questo allenamento dallo storico?',
      'sessione': 'Sessione',
      'allenamento_non_trovato': 'Allenamento non trovato.',
      'termina': 'Termina',
      'allenamento_salvato': 'Allenamento salvato nello storico!',
      'sessione_libera_vuota':
          'Sessione libera vuota.\nPremi "+ Aggiungi esercizio" per iniziare a registrare.',
      'aggiungi_esercizio_sessione': 'Aggiungi esercizio alla sessione',
      'numero_serie': 'Numero di serie',
      'aggiungi': 'Aggiungi',
      'rimuovi_da_sessione': 'Rimuovi esercizio dalla sessione',
      'peso_kg': 'Peso (kg)',
      'fatto': 'Fatto',
      'togli_serie': 'Togli serie',
      'aggiungi_serie': 'Aggiungi serie',
      'ferma_salva_secondi': 'Ferma e salva secondi',
      'cronometra_serie': 'Cronometra serie',
      'pausa': 'Pausa',
      'crono': 'Crono',
      'avvia': 'Avvia',
      'azzera': 'Azzera',
      'crono_serie_attivo':
          'Cronometro serie attivo: premi Stop sulla riga per salvare i secondi.',
      'crono_suggerimento': 'Ideale per Plank ed esercizi isometrici.',
      'benvenuto_sottotitolo':
        'Tieni traccia di schede, pesi e progressi ovunque ti alleni.',
    'nuovo_utente': 'Nuovo utente',
    'ho_gia_codice': 'Ho già un codice',
    'tuo_codice_univoco': 'Il tuo codice personale',
    'spiegazione_nuovo_codice':
        'Conservalo nelle Impostazioni: ti servirà per recuperare o sincronizzare i tuoi allenamenti su altri dispositivi.',
    'copia_codice': 'Copia codice',
    'codice_copiato': 'Codice copiato negli appunti!',
    'rigenera_codice': 'Genera un altro codice',
    'inizia_nuovo_utente': 'Inizia con questo codice',
    'inserisci_vecchio_codice': 'Inserisci il tuo codice FIT-XXXXXX',
    'spiegazione_vecchio_codice':
        'Inserisci il codice generato in precedenza per collegare questo dispositivo al tuo profilo.',
    'errore_codice_non_valido':
        'Codice non valido. Inserisci 6 caratteri alfanumerici (es. FIT-A1B2C3).',
    'recupera_e_inizia': 'Collega codice e inizia',
    'codice_utente_titolo': 'Codice utente',
    'codice_utente_sottotitolo':
        'Identificativo univoco per il backup e la sincronizzazione cloud',
    'cambia_codice': 'Inserisci un altro codice',
    'cambia_codice_avviso':
        'Inserisci un codice FIT-XXXXXX esistente per collegare un altro profilo.',
        'web_solo_codice_avviso':
        'Nella versione Web puoi accedere solo collegando un codice FIT-XXXXXX già creato dall\'app mobile.',
    'verifica_codice_in_corso': 'Verifica del codice...',
    'errore_codice_non_trovato':
        'Codice non trovato nel database. Controlla di averlo scritto correttamente.',
    },
    'en': {
      'tab_esercizi': 'Exercises',
      'tab_schede': 'Workouts',
      'tab_registro': 'Log',
      'tab_impostazioni': 'Settings',
      'impostazioni_lingua_titolo': 'App language',
      'impostazioni_lingua_sottotitolo': 'Choose the interface language',
      'italiano': 'Italian',
      'inglese': 'English',
      'impostazioni_cloud_titolo': 'Cloud Sync (Coming soon)',
      'impostazioni_cloud_sottotitolo':
          'Here you will find your unique FIT-XXXXXX code to sync data between mobile and web.',
      'nuovo_esercizio': 'New exercise',
      'nuovo_esercizio_titolo': 'New Exercise',
      'nome_esercizio': 'Exercise name',
      'hint_nome_esercizio': 'e.g. Barbell Hip Thrust',
      'categoria': 'Category',
      'esercizio_a_tempo': 'Timed exercise',
      'esercizio_a_tempo_sub': 'Measure seconds instead of reps',
      'a_tempo_badge': 'Timed',
      'annulla': 'Cancel',
      'salva': 'Save',
      'chiudi': 'Close',
      'conferma': 'Confirm',
      'elimina': 'Delete',
      'elimina_esercizio': 'Delete exercise',
      'nessun_esercizio_categoria': 'No exercises in this category.',
      'nessuna_scheda': 'No saved workouts',
      'nessuna_scheda_sub':
          'Create your first workout routine with sets, reps, weight and notes.',
      'nuova_scheda': 'New workout',
      'modifica_scheda': 'Edit Workout',
      'nuova_scheda_titolo': 'New Workout',
      'nome_scheda': 'Workout name',
      'hint_nome_scheda': 'e.g. Workout A — Push',
      'aggiungi_esercizio': 'Add exercise',
      'modifica_esercizio': 'Edit Exercise',
      'esercizio': 'Exercise',
      'serie': 'Sets',
      'ripetizioni': 'Reps',
      'secondi': 'Seconds',
      'secondi_unita': 'Seconds (s)',
      'peso_target_opz': 'Target weight (kg) — optional',
      'hint_peso': 'e.g. 60 or 12.5',
      'note_opz': 'Notes — optional',
      'hint_note': 'e.g. 90s rest, pause at chest',
      'note_prefisso': 'Notes',
      'err_nome_scheda': 'Please enter a workout name.',
      'err_almeno_un_esercizio': 'Add at least one exercise to the workout.',
      'nessun_esercizio_scheda':
          'No exercises added yet.\nTap "Add exercise" to build your workout.',
      'rimuovi_dalla_scheda': 'Remove from workout',
      'elimina_scheda_titolo': 'Delete workout',
      'elimina_scheda_domanda': 'Do you want to delete this workout?',
      'modifica': 'Edit',
      'avvia_allenamento': 'Start workout',
      'scegli_esercizio': 'Choose exercise',
      'avvio_rapido': 'Quick start',
      'avvio_rapido_sub':
          'Choose a saved workout or log individual exercises on the fly.',
      'avvia_da_scheda': 'Start from workout',
      'sessione_libera': 'Free session',
      'nessuna_scheda_snackbar':
          'No saved workouts yet. Create one in Workouts or start a free session!',
      'storico_allenamenti': 'Workout history',
      'nessun_allenamento':
          'No workouts logged yet.\nStart your first session above!',
      'in_corso': 'In progress',
      'elimina_allenamento_titolo': 'Delete workout',
      'elimina_allenamento_domanda':
          'Do you want to delete this workout from history?',
      'sessione': 'Session',
      'allenamento_non_trovato': 'Workout not found.',
      'termina': 'Finish',
      'allenamento_salvato': 'Workout saved to history!',
      'sessione_libera_vuota':
          'Empty free session.\nTap "+ Add exercise" to start logging.',
      'aggiungi_esercizio_sessione': 'Add exercise to session',
      'numero_serie': 'Number of sets',
      'aggiungi': 'Add',
      'rimuovi_da_sessione': 'Remove exercise from session',
      'peso_kg': 'Weight (kg)',
      'fatto': 'Done',
      'togli_serie': 'Remove set',
      'aggiungi_serie': 'Add set',
      'ferma_salva_secondi': 'Stop and save seconds',
      'cronometra_serie': 'Time this set',
      'pausa': 'Rest',
      'crono': 'Stopwatch',
      'avvia': 'Start',
      'azzera': 'Reset',
      'crono_serie_attivo':
          'Set stopwatch running: tap Stop on the row to save seconds.',
      'crono_suggerimento': 'Ideal for Plank and isometric exercises.',
      'benvenuto_sottotitolo':
        'Track routines, weights and progress wherever you train.',
    'nuovo_utente': 'New user',
    'ho_gia_codice': 'I have a code',
    'tuo_codice_univoco': 'Your personal code',
    'spiegazione_nuovo_codice':
        'Keep it safe in Settings: you will need it to restore or sync your workouts across devices.',
    'copia_codice': 'Copy code',
    'codice_copiato': 'Code copied to clipboard!',
    'rigenera_codice': 'Generate another code',
    'inizia_nuovo_utente': 'Start with this code',
    'inserisci_vecchio_codice': 'Enter your FIT-XXXXXX code',
    'spiegazione_vecchio_codice':
        'Enter your previously generated code to link this device to your profile.',
    'errore_codice_non_valido':
        'Invalid code. Enter 6 alphanumeric characters (e.g. FIT-A1B2C3).',
    'recupera_e_inizia': 'Link code and start',
    'codice_utente_titolo': 'User code',
    'codice_utente_sottotitolo':
        'Unique identifier for cloud backup and sync',
    'cambia_codice': 'Enter another code',
    'cambia_codice_avviso':
        'Enter an existing FIT-XXXXXX code to link another profile.',
        'web_solo_codice_avviso':
        'On the Web version you can only sign in by linking a FIT-XXXXXX code created on the mobile app.',
    'verifica_codice_in_corso': 'Verifying code...',
    'errore_codice_non_trovato':
        'Code not found in the database. Please check that you entered it correctly.',
    },
  };
}