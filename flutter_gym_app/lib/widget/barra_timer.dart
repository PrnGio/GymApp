import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../stati/allenamento_provider.dart';
import '../stati/lingua_provider.dart';

class ControllerTimer extends ChangeNotifier {
  int _durataImpostata = 60;
  int _secondiRimanenti = 60;
  bool _inEsecuzione = false;
  bool _scaduto = false;
  bool _disposed = false;
  bool suonoAttivo = true;
  Timer? _timer;

  int get secondiRimanenti => _secondiRimanenti;
  bool get inEsecuzione => _inEsecuzione;
  bool get scaduto => _scaduto;

  void _fermaTimerInterno() {
    _timer?.cancel();
    _timer = null;
  }

  /// Modifica il tempo di +/- 10 secondi senza avviare il timer
  void modificaSecondi(int delta) {
    final nuovoValore = (_secondiRimanenti + delta).clamp(10, 3600);
    _secondiRimanenti = nuovoValore;
    if (!_inEsecuzione) {
      _durataImpostata = nuovoValore;
    }
    _scaduto = false;
    notifyListeners();
  }

  void togglePlayPausa() {
    if (_inEsecuzione) {
      _fermaTimerInterno();
      _inEsecuzione = false;
      notifyListeners();
      return;
    }

    if (_secondiRimanenti <= 0) {
      _secondiRimanenti = _durataImpostata;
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
    _secondiRimanenti = _durataImpostata;
    notifyListeners();
  }

  Future<void> _notificaFineTimer() async {
    for (int i = 0; i < 3; i++) {
      if (_disposed) return;
      await HapticFeedback.vibrate();
      if (suonoAttivo) {
        await SystemSound.play(SystemSoundType.alert);
      }
      if (i < 2) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }
  }

  void _avviaTick() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondiRimanenti > 1) {
        _secondiRimanenti--;
        notifyListeners();
      } else {
        _secondiRimanenti = 0;
        _inEsecuzione = false;
        _scaduto = true;
        _fermaTimerInterno();
        _notificaFineTimer();
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _fermaTimerInterno();
    super.dispose();
  }
}

class BarraTimer extends StatelessWidget {
  final ControllerTimer controller;

  const BarraTimer({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final lingua = context.watch<LinguaProvider>();
    controller.suonoAttivo =
        context.select<AllenamentoProvider, bool>((p) => p.suonoTimerAttivo);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final colorScheme = Theme.of(context).colorScheme;
        final coloreSfondo = controller.scaduto
            ? colorScheme.tertiaryContainer
            : colorScheme.surfaceContainerHigh;
        final coloreTesto = controller.scaduto
            ? colorScheme.onTertiaryContainer
            : colorScheme.onSurface;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: coloreSfondo,
            border: Border(
              bottom: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
          ),
          child: Row(
            children: [
              // Tasto -10s
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(44, 38),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => controller.modificaSecondi(-10),
                child: const Text(
                  '-10',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 6),

              // Campo tempo in secondi
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Text(
                  '${controller.secondiRimanenti}s',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: coloreTesto,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Tasto +10s
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(44, 38),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => controller.modificaSecondi(10),
                child: const Text(
                  '+10',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),

              const Spacer(),

              // Tasto Play / Pausa
              IconButton.filled(
                tooltip: controller.inEsecuzione
                    ? lingua.t('pausa')
                    : lingua.t('avvia'),
                onPressed: controller.togglePlayPausa,
                icon: Icon(
                  controller.inEsecuzione
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
              ),
              const SizedBox(width: 4),

              // Tasto Reset
              IconButton.outlined(
                tooltip: lingua.t('azzera'),
                onPressed: controller.reset,
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
        );
      },
    );
  }
}