import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum ModalitaTimer { recupero, cronometro }

class ControllerTimer extends ChangeNotifier {
  ModalitaTimer _modalita = ModalitaTimer.recupero;
  int _durataRecuperoDefault = 90;
  int _secondiRimanenti = 90;
  int _secondiTrascorsi = 0;
  bool _inEsecuzione = false;
  bool _scaduto = false;
  String? _chiaveSerieAttiva;
  Timer? _timer;

  ModalitaTimer get modalita => _modalita;
  int get durataRecuperoDefault => _durataRecuperoDefault;
  int get secondiRimanenti => _secondiRimanenti;
  int get secondiTrascorsi => _secondiTrascorsi;
  bool get inEsecuzione => _inEsecuzione;
  bool get scaduto => _scaduto;
  String? get chiaveSerieAttiva => _chiaveSerieAttiva;

  void _fermaTimerInterno() {
    _timer?.cancel();
    _timer = null;
  }

  void cambiaModalita(ModalitaTimer nuovaModalita) {
    if (_modalita == nuovaModalita) return;
    _fermaTimerInterno();
    _modalita = nuovaModalita;
    _inEsecuzione = false;
    _scaduto = false;
    _chiaveSerieAttiva = null;
    _secondiRimanenti = _durataRecuperoDefault;
    _secondiTrascorsi = 0;
    notifyListeners();
  }

  /// Avvia il conto alla rovescia per il recupero tra le serie
  void avviaRecupero([int? secondi]) {
    _fermaTimerInterno();
    _modalita = ModalitaTimer.recupero;
    if (secondi != null) {
      _durataRecuperoDefault = secondi;
    }
    _secondiRimanenti = _durataRecuperoDefault;
    _scaduto = false;
    _chiaveSerieAttiva = null;
    _inEsecuzione = true;

    _avviaTick();
    notifyListeners();
  }

  void aggiungiSecondi(int delta) {
    if (_modalita != ModalitaTimer.recupero) {
      _modalita = ModalitaTimer.recupero;
      _secondiRimanenti = _durataRecuperoDefault;
    }
    _secondiRimanenti = (_secondiRimanenti + delta).clamp(5, 3600);
    _scaduto = false;
    notifyListeners();
  }

  /// Avvia il cronometro crescente (libero o collegato a una serie di Plank/isometria)
  void avviaCronometro({String? chiaveSerie}) {
    _fermaTimerInterno();
    _modalita = ModalitaTimer.cronometro;
    _secondiTrascorsi = 0;
    _scaduto = false;
    _chiaveSerieAttiva = chiaveSerie;
    _inEsecuzione = true;

    _avviaTick();
    notifyListeners();
  }

  /// Ferma il cronometro e restituisce i secondi misurati
  int fermaEPrendiSecondi() {
    _fermaTimerInterno();
    final risultato = _secondiTrascorsi;
    _inEsecuzione = false;
    _chiaveSerieAttiva = null;
    notifyListeners();
    return risultato;
  }

  void togglePlayPausa() {
    if (_inEsecuzione) {
      _fermaTimerInterno();
      _inEsecuzione = false;
      notifyListeners();
      return;
    }

    if (_modalita == ModalitaTimer.recupero && _secondiRimanenti <= 0) {
      _secondiRimanenti = _durataRecuperoDefault;
    }
    _scaduto = false;
    _inEsecuzione = true;
    _avviaTick();
    notifyListeners();
  }

  void reset() {
    _fermaTimerInterno();
    _inEsecuzione = false;
    _scaduto = false;
    _chiaveSerieAttiva = null;
    _secondiRimanenti = _durataRecuperoDefault;
    _secondiTrascorsi = 0;
    notifyListeners();
  }

  void _avviaTick() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_modalita == ModalitaTimer.recupero) {
        if (_secondiRimanenti > 1) {
          _secondiRimanenti--;
          notifyListeners();
        } else {
          _secondiRimanenti = 0;
          _inEsecuzione = false;
          _scaduto = true;
          _fermaTimerInterno();
          HapticFeedback.heavyImpact();
          notifyListeners();
        }
      } else {
        _secondiTrascorsi++;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _fermaTimerInterno();
    super.dispose();
  }
}

class BarraTimer extends StatelessWidget {
  final ControllerTimer controller;

  const BarraTimer({super.key, required this.controller});

  String _formattaTempo(int secondiTotali) {
    final min = (secondiTotali ~/ 60).toString().padLeft(2, '0');
    final sec = (secondiTotali % 60).toString().padLeft(2, '0');
    return '$min:$sec';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final colorScheme = Theme.of(context).colorScheme;
        final isRecupero = controller.modalita == ModalitaTimer.recupero;
        final secondiMostrati = isRecupero
            ? controller.secondiRimanenti
            : controller.secondiTrascorsi;

        final coloreSfondo = controller.scaduto
            ? colorScheme.tertiaryContainer
            : colorScheme.surfaceContainerHigh;

        final coloreTesto = controller.scaduto
            ? colorScheme.onTertiaryContainer
            : colorScheme.onSurface;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(
            color: coloreSfondo,
            border: Border(
              bottom: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  // Selettore Recupero / Cronometro
                  SegmentedButton<ModalitaTimer>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    segments: const [
                      ButtonSegment(
                        value: ModalitaTimer.recupero,
                        label: Text('Pausa'),
                        icon: Icon(Icons.hourglass_bottom, size: 16),
                      ),
                      ButtonSegment(
                        value: ModalitaTimer.cronometro,
                        label: Text('Crono'),
                        icon: Icon(Icons.timer_outlined, size: 16),
                      ),
                    ],
                    selected: {controller.modalita},
                    onSelectionChanged: (scelta) {
                      controller.cambiaModalita(scelta.first);
                    },
                  ),
                  const Spacer(),
                  // Display digitale
                  Text(
                    _formattaTempo(secondiMostrati),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: coloreTesto,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Pulsante Play/Pausa
                  IconButton.filled(
                    tooltip: controller.inEsecuzione ? 'Pausa' : 'Avvia',
                    onPressed: controller.togglePlayPausa,
                    icon: Icon(
                      controller.inEsecuzione
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Pulsante Reset
                  IconButton.outlined(
                    tooltip: 'Azzera',
                    onPressed: controller.reset,
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Controlli rapidi contestuali
              if (isRecupero)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final preset in [60, 90, 120, 180])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text('${preset}s'),
                            visualDensity: VisualDensity.compact,
                            selected:
                                controller.durataRecuperoDefault == preset &&
                                    !controller.scaduto,
                            onSelected: (_) => controller.avviaRecupero(preset),
                          ),
                        ),
                      ActionChip(
                        label: const Text('-15s'),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => controller.aggiungiSecondi(-15),
                      ),
                      const SizedBox(width: 6),
                      ActionChip(
                        label: const Text('+15s'),
                        visualDensity: VisualDensity.compact,
                        onPressed: () => controller.aggiungiSecondi(15),
                      ),
                    ],
                  ),
                )
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    controller.chiaveSerieAttiva != null
                        ? 'Cronometro serie attivo: premi Stop sulla riga per salvare i secondi.'
                        : 'Ideale per Plank ed esercizi isometrici.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}