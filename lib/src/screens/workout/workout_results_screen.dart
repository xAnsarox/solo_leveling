import 'package:flutter/material.dart';
import '../../services/xp_calculator.dart';

// Pantalla que se muestra al terminar un entrenamiento, mostrando la experiencia
class WorkoutResultsScreen extends StatelessWidget {
  final XpBreakdown breakdown;
  final String routineName;
  final int elapsedSeconds;
  final bool leveledUpGlobal;
  final int? newGlobalLevel;
  final bool leveledUpMastery;
  final int? newMasteryLevel;
  final String characterId;

  const WorkoutResultsScreen({
    super.key,
    required this.breakdown,
    required this.routineName,
    required this.elapsedSeconds,
    required this.leveledUpGlobal,
    required this.newGlobalLevel,
    required this.leveledUpMastery,
    required this.newMasteryLevel,
    required this.characterId,
  });

  // Formatea el tiempo
  String _formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool anyLevelUp = leveledUpGlobal || leveledUpMastery;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resumen', style: TextStyle(fontWeight: FontWeight.bold)),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Nombre de la rutina
              Text(
                routineName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),

              // Tiempo empleado
              Text(
                '${breakdown.timeMinutes} min · ${_formatDuration(elapsedSeconds)}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),

              // XP total
              Container(
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Text(
                      'XP GANADA',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '+${breakdown.total}',
                      style: const TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.w900,
                        color: Colors.blue,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              Text(
                'Desglose',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              _row(
                context,
                Icons.fitness_center,
                'Base',
                '+${breakdown.base}',
                Colors.blue,
              ),
              _row(
                context,
                Icons.timer_outlined,
                'Tiempo (${breakdown.timeMinutes} min)',
                breakdown.timeBonus > 0 ? '+${breakdown.timeBonus}' : '0',
                Colors.teal,
              ),
              _row(
                context,
                Icons.local_fire_department,
                'Racha',
                breakdown.streakBonus > 0 ? '+${breakdown.streakBonus}' : '0',
                Colors.orange,
              ),
              if (breakdown.firstOfDayBonus > 0)
                _row(
                  context,
                  Icons.wb_sunny_outlined,
                  'Primer entrenamiento del día',
                  '+${breakdown.firstOfDayBonus}',
                  Colors.amber,
                ),
              if (breakdown.repetitionPenalty > 0)
                _row(
                  context,
                  Icons.repeat,
                  'Repetición (${breakdown.repeatedRoutine}× esta semana)',
                  '-${breakdown.repetitionPenalty}',
                  Colors.redAccent,
                ),

                // Si hay alguna subida de nivel, tanto de maestría como de usuario, se muestra un container en la parte inferior
              if (anyLevelUp) ...[
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.celebration, color: Colors.amber, size: 22),
                          SizedBox(width: 8),
                          Text(
                            '¡NIVEL AUMENTADO!',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Colors.blue,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (leveledUpGlobal && newGlobalLevel != null)
                        Text(
                          'Tu Nivel de Atleta ha subido a $newGlobalLevel.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 15),
                        ),
                      if (leveledUpMastery && newMasteryLevel != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Tu Maestría con ${characterId.toUpperCase()} ha subido a $newMasteryLevel.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 32),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () =>
                      Navigator.popUntil(context, (route) => route.isFirst),
                  child: const Text(
                    'CONTINUAR',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget para construir cada uno de los elementos de desglose
  Widget _row(BuildContext context, IconData icon, String label, String value,
      Color iconColor) {
    final theme = Theme.of(context);
    final isNegative = value.startsWith('-');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isNegative ? Colors.red : Colors.blue,
            ),
          ),
        ],
      ),
    );
  }
}
