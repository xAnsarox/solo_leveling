import 'package:flutter/material.dart';
import 'active_workout_screen.dart';

class RoutinePreviewScreen extends StatelessWidget {
  final String routineId;
  final String routineName;
  final int duration;
  final List<dynamic> exercises;

  const RoutinePreviewScreen({
    super.key,
    required this.routineId,
    required this.routineName,
    required this.duration,
    required this.exercises,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(routineName, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Cabecera resumen
            Container(
              padding: const EdgeInsets.all(16),
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.timer, color: Colors.blue),
                      const SizedBox(width: 8),
                      Text('$duration min'),
                    ],
                  ),
                  Row(
                    children: [
                      const Icon(
                        Icons.format_list_numbered,
                        color: Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      Text('${exercises.length} Ejercicios'),
                    ],
                  ),
                ],
              ),
            ),

            // Lista de ejercicios
            Expanded(
              child: exercises.isEmpty
                  ? const Center(
                      child: Text('Esta rutina no tiene ejercicios asignados.'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: exercises.length,
                      itemBuilder: (context, index) {
                        var ejercicio =
                            exercises[index] as Map<String, dynamic>;
                        String nombre =
                            ejercicio['nombre'] ?? 'Ejercicio desconocido';
                        int series =
                            int.tryParse(
                              ejercicio['series']?.toString() ?? '0',
                            ) ??
                            0;
                        int repeticiones =
                            int.tryParse(
                              ejercicio['repeticiones']?.toString() ?? '0',
                            ) ??
                            0;
                        String unidad =
                            (ejercicio['unidad'] as String?) ?? 'reps';
                        final String unitLabel = unidad == 'segundos'
                            ? 'seg'
                            : 'reps';

                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: Theme.of(context).dividerColor,
                            ),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primary,
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimary,
                                ),
                              ),
                            ),
                            title: Text(
                              nombre,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            subtitle: Text(
                              '$series series  x  $repeticiones $unitLabel',
                              style: TextStyle(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SizedBox(
            height: 60,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ActiveWorkoutScreen(
                      routineId: routineId,
                      routineName: routineName,
                      exercises: exercises,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'INICIAR ENTRENAMIENTO',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
