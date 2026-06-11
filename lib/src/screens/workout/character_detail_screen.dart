import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/character_icon_builder.dart';
import 'routine_preview_screen.dart';

class CharacterDetailScreen extends StatelessWidget {
  final String characterId;
  final String name;
  final String description;
  final String icon;
  final String archetype;

  const CharacterDetailScreen({
    super.key,
    required this.characterId,
    required this.name,
    required this.description,
    required this.icon,
    required this.archetype,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              //  CABECERA DEL PERSONAJE 
              Center(child: buildCharacterIcon(icon)),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Chip(
                  label: Text(
                    archetype.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: _getColorPorArquetipo(archetype),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                description,
                style: const TextStyle(fontSize: 16, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const Divider(height: 48, thickness: 2),

              // DATOS DE AFINIDAD
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(user?.uid)
                    .collection('affinities')
                    .doc(characterId)
                    .snapshots(),
                builder: (context, affinitySnapshot) {
                  if (affinitySnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  int masteryLevel = 1;
                  int affinityXp = 0;

                  if (affinitySnapshot.hasData &&
                      affinitySnapshot.data!.exists) {
                    var data =
                        affinitySnapshot.data!.data() as Map<String, dynamic>;
                    masteryLevel =
                        int.tryParse(
                          data['nivel_maestria']?.toString() ?? '1',
                        ) ??
                        1;
                    affinityXp =
                        int.tryParse(data['xp_afinidad']?.toString() ?? '0') ??
                        0;
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tu Progreso',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: Theme.of(context).dividerColor,
                          ),
                        ),
                        child: ListTile(
                          leading: const Icon(
                            Icons.star,
                            color: Colors.amber,
                            size: 40,
                          ),
                          title: Text(
                            'Nivel de Afinidad: $masteryLevel',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('XP de Afinidad: $affinityXp'),
                        ),
                      ),
                      const Divider(height: 48, thickness: 2),

                      // RUTINAS DE ENTRENAMIENTO
                      const Text(
                        'Rutinas de Entrenamiento',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('routines')
                            .where('id_personaje', isEqualTo: characterId)
                            .snapshots(),
                        builder: (context, routineSnapshot) {
                          if (routineSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          // Placeholder si no hay rutinas
                          if (!routineSnapshot.hasData ||
                              routineSnapshot.data!.docs.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  'Aún no hay rutinas diseñadas para este héroe.',
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            );
                          }

                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: routineSnapshot.data!.docs.length,
                            itemBuilder: (context, index) {
                              var routineData =
                                  routineSnapshot.data!.docs[index].data()
                                      as Map<String, dynamic>;
                              String routineName =
                                  routineData['nombre'] ?? 'Entrenamiento';
                              int requiredLevel =
                                  int.tryParse(
                                    routineData['nivel_requerido']
                                            ?.toString() ??
                                        '1',
                                  ) ??
                                  1;
                              int duration =
                                  int.tryParse(
                                    routineData['duracion_estimada']
                                            ?.toString() ??
                                        '0',
                                  ) ??
                                  0;
                              List<dynamic> listaEjercicios =
                                  routineData['ejercicios'] ?? [];

                              bool isUnlocked = masteryLevel >= requiredLevel;

                              final scheme = Theme.of(context).colorScheme;

                              // Cards con cada uno de los entrenamientos
                              return Card(
                                elevation: 0,
                                color: isUnlocked
                                    ? scheme.surface
                                    : scheme.surfaceContainerHighest,
                                margin: const EdgeInsets.only(bottom: 8.0),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: isUnlocked
                                        ? _getColorPorArquetipo(
                                            archetype,
                                          ).withOpacity(0.5)
                                        : Theme.of(context).dividerColor,
                                    width: 1,
                                  ),
                                ),
                                child: ListTile(
                                  leading: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isUnlocked
                                          ? _getColorPorArquetipo(
                                              archetype,
                                            ).withOpacity(0.1)
                                          : scheme.surfaceContainerHigh,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      isUnlocked
                                          ? Icons.fitness_center
                                          : Icons.lock,
                                      color: isUnlocked
                                          ? _getColorPorArquetipo(archetype)
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  title: Text(
                                    routineName,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: isUnlocked
                                          ? scheme.onSurface
                                          : scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  subtitle: Text('Duración: $duration min'),
                                  trailing: Chip(
                                    label: Text('Nivel $requiredLevel'),
                                    backgroundColor: isUnlocked
                                        ? Colors.green.shade50
                                        : Colors.red.shade50,
                                    labelStyle: TextStyle(
                                      color: isUnlocked
                                          ? Colors.green.shade700
                                          : Colors.red.shade700,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    side: BorderSide.none,
                                  ),
                                  onTap: () {
                                    if (isUnlocked) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              RoutinePreviewScreen(
                                                routineId: routineSnapshot
                                                    .data!
                                                    .docs[index]
                                                    .id,
                                                routineName: routineName,
                                                duration: duration,
                                                exercises: listaEjercicios,
                                              ),
                                        ),
                                      );
                                    } else {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Alcanza el Nivel $requiredLevel de afinidad para desbloquear.',
                                          ),
                                          backgroundColor: Colors.blueGrey[800],
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  },
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getColorPorArquetipo(String arquetipo) {
    switch (arquetipo.toLowerCase()) {
      case 'fuerza':
        return Colors.red;
      case 'cardio':
        return Colors.blue;
      case 'flexibilidad':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }
}
