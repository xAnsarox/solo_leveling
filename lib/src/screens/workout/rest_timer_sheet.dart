import 'dart:async';
import 'package:flutter/material.dart';

class RestTimerSheet extends StatefulWidget {
  final int initialSeconds;

  const RestTimerSheet({super.key, this.initialSeconds = 30});

  @override
  State<RestTimerSheet> createState() => _RestTimerSheetState();
}

class _RestTimerSheetState extends State<RestTimerSheet> {
  late int _timeLeft;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timeLeft = widget.initialSeconds;
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_timeLeft > 0) {
          _timeLeft--;
        } else {
          // Cuando llega a 0, detenemos el reloj y cerramos la pestaña
          _timer?.cancel();
          Navigator.pop(context);
        }
      });
    });
  }

  void _adjustTime(int seconds) {
    setState(() {
      _timeLeft += seconds;
      if (_timeLeft < 0) _timeLeft = 0; // Evitamos tiempos negativos
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Formatear segundos a texto MM:SS
  String get _formattedTime {
    int minutes = _timeLeft ~/ 60;
    int seconds = _timeLeft % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 600;
    
    // Calculamos el progreso para el círculo visual
    double progress = _timeLeft / widget.initialSeconds;
    if (progress > 1.0) progress = 1.0;

    // Tamaños responsivos
    double clockSize = isSmallScreen ? 120 : 150;
    double titleFontSize = isSmallScreen ? 16 : 20;
    double timerFontSize = isSmallScreen ? 32 : 40;
    double verticalPadding = isSmallScreen ? 20 : 32;
    double horizontalPadding = isSmallScreen ? 16 : 24;
    double spacingBetween = isSmallScreen ? 20 : 32;
    double buttonHeight = isSmallScreen ? 48 : 56;

    return Container(
      padding: EdgeInsets.symmetric(vertical: verticalPadding, horizontal: horizontalPadding),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(
          color: theme.colorScheme.onSurface.withOpacity(0.06),
          width: 1,
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'DESCANSO',
              style: TextStyle(
                fontSize: titleFontSize,
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.onSurfaceVariant,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: spacingBetween),
            
            // Reloj circular
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: clockSize,
                  height: clockSize,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: clockSize * 0.08,
                    backgroundColor: theme.colorScheme.surfaceVariant,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _timeLeft <= 5 ? theme.colorScheme.error : theme.colorScheme.primary,
                    ),
                  ),
                ),
                Text(
                  _formattedTime,
                  style: TextStyle(fontSize: timerFontSize, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
                ),
              ],
            ),
            
            SizedBox(height: spacingBetween),
            
            // Botones de ajuste de tiempo
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => _adjustTime(-15),
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    foregroundColor: theme.colorScheme.onSurface,
                    side: BorderSide(color: theme.colorScheme.onSurface.withOpacity(0.12)),
                  ),
                  child: const Text('-15s'),
                ),
                const SizedBox(width: 16),
                OutlinedButton(
                  onPressed: () => _adjustTime(15),
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    foregroundColor: theme.colorScheme.onSurface,
                    side: BorderSide(color: theme.colorScheme.onSurface.withOpacity(0.12)),
                  ),
                  child: const Text('+15s'),
                ),
              ],
            ),
            
            SizedBox(height: spacingBetween),
            
            // Botón de saltar
            SizedBox(
              width: double.infinity,
              height: buttonHeight,
              child: ElevatedButton(
                onPressed: () {
                  _timer?.cancel();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 2,
                ),
                child: Text('SALTAR DESCANSO', style: TextStyle(fontSize: isSmallScreen ? 14 : 16, fontWeight: FontWeight.bold)),
              ),
            ),
            SizedBox(height: isSmallScreen ? 8 : 16),
          ],
        ),
      ),
    );
  }
}