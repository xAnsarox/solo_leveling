import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'radar_chart_widget.dart';
import 'heatmap_calendar_widget.dart';
import '../../services/character_icon_builder.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    // DefaultTabController gestiona las pestañas
    return DefaultTabController(
      length: 2, // Número de pestañas
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Mis Estadísticas',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          bottom: TabBar(
            labelColor: Theme.of(context).colorScheme.primary,
            unselectedLabelColor: Theme.of(
              context,
            ).colorScheme.onSurfaceVariant,
            indicatorColor:
                Colors.green, // La rayita que marca la pestaña activa
            tabs: const [
              Tab(icon: Icon(Icons.radar), text: 'Atributos'),
              Tab(icon: Icon(Icons.calendar_month), text: 'Constancia'),
            ],
          ),
        ),

        // TabBarView muestra una pantalla u otra según la pestaña elegida
        body: SafeArea(
          top: false,
          child: TabBarView(
            children: [
              // PESTAÑA 1: GRÁFICO DE ARAÑA + CONTADOR DE RUTINAS
              SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const RadarChartWidget(),

                    const SizedBox(height: 24),
                    const Divider(height: 1),
                    const SizedBox(height: 16),

                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Entrenamientos completados',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _RoutineCounterList(userId: user?.uid),
                  ],
                ),
              ),

              // PESTAÑA 2: CALENDARIO + HISTORIAL
              SingleChildScrollView(
                child: Column(
                  children: [
                    // Calendario mensual
                    const HeatmapCalendarWidget(),

                    const Divider(height: 32, thickness: 2),

                    // Título de la lista
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Historial Reciente',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _WorkoutHistoryList(userId: user?.uid),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget con el contador de entrenamientos por rutina (Pestaña 1)
class _RoutineCounterList extends StatelessWidget {
  final String? userId;

  const _RoutineCounterList({required this.userId});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<QuerySnapshot>(
      // Query que devuelve todos los entrenamientos del usuario
      stream: FirebaseFirestore.instance
          .collection('workout_logs')
          .where('id_usuario', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Text(
            'Error al cargar los entrenamientos.',
            style: TextStyle(color: theme.colorScheme.error),
          );
        }
        final docs = snapshot.data?.docs ?? const [];
        if (docs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Aún no has completado ningún entrenamiento.',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          );
        }

        // Creamos el mapa que nos permite contar cuantas veces se ha completado cada rutina
        final Map<String, int> counts = {};
        final Map<String, String?> routineIdForKey = {}; // Necesario para mostrar el icono del personaje asociado a la rutina
        for (final doc in docs) {
          final data = doc.data() as Map<String, dynamic>;
          final String key =
              (data['nombre_rutina'] as String); 
          counts[key] = (counts[key] ?? 0) + 1;
          if (data['id_rutina'] != null) {
            routineIdForKey[key] = data['id_rutina'] as String?;
          }
        }

        // Ordenamos las rutinas por número de entrenamientos completados
        final entries = counts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        // Lo mostramos todo en una columna de cards
        return Column(
          children: [
            for (final entry in entries)
              Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: theme.dividerColor),
                ),
                child: ListTile(
                  leading: FutureBuilder<String?>(
                    future: () async {
                      final routineId = routineIdForKey[entry.key];
                      if (routineId != null && routineId.isNotEmpty) {
                        final routineDoc = await FirebaseFirestore.instance
                            .collection('routines')
                            .doc(routineId)
                            .get();
                        if (routineDoc.exists) {
                          final rdata =
                              routineDoc.data() as Map<String, dynamic>;
                          final rp = rdata['id_personaje'] as String?;
                          if (rp != null && rp.isNotEmpty) {
                            final charDoc = await FirebaseFirestore.instance
                                .collection('characters')
                                .doc(rp)
                                .get();
                            if (charDoc.exists) {
                              final cdata =
                                  charDoc.data() as Map<String, dynamic>;
                              return (cdata['imageUrl'] as String?) ??
                                  (cdata['icon'] as String?);
                            }
                          }
                        }
                      }

                      return null;
                    }(),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return CircleAvatar(
                          backgroundColor: Colors.blue.withOpacity(0.08),
                          child: const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        );
                      }
                      final image = snap.data;
                      if (image != null && image.isNotEmpty) {
                        return SizedBox(
                          width: 48,
                          height: 48,
                          child: buildCharacterIcon(image, size: 48),
                        );
                      }
                      return CircleAvatar(
                        backgroundColor: Colors.blue.withOpacity(0.12),
                        child: const Icon(
                          Icons.fitness_center,
                          color: Colors.blue,
                        ),
                      );
                    },
                  ),
                  title: Text(
                    entry.key,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  trailing: Text(
                    entry.value == 1 ? '1 vez' : '${entry.value} veces',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

// Widget con el historial de entrenamientos (Pestaña 2)
class _WorkoutHistoryList extends StatelessWidget {
  final String? userId;

  const _WorkoutHistoryList({required this.userId});

  @override
  Widget build(BuildContext context) {
    if (userId == null) {
      return Padding(
        padding: const EdgeInsets.all(32.0),
        child: Text(
          'Aún no hay entrenamientos.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('workout_logs')
          .where('id_usuario', isEqualTo: userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(32.0),
            child: CircularProgressIndicator(),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(32.0),
            child: Text(
              'Aún no hay entrenamientos.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        var logs = snapshot.data!.docs;
        logs.sort(
          (a, b) => (b['fecha_hora'] as Timestamp).compareTo(
            a['fecha_hora'] as Timestamp,
          ),
        );

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: logs.length,
          itemBuilder: (context, index) {
            var logData = logs[index].data() as Map<String, dynamic>;
            DateTime date = (logData['fecha_hora'] as Timestamp).toDate();
            String fecha =
                '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} - ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
            int xp = int.tryParse(logData['xp_ganada']?.toString() ?? '0') ?? 0;

            final String nombreRutina =
                (logData['nombre_rutina'] as String?) ??
                (logData['id_rutina'] as String?) ??
                'Desconocida';

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: ListTile(
                leading: FutureBuilder<String?>(
                  future: () async {
                    final routineId = logData['id_rutina'] as String?;
                    if (routineId != null && routineId.isNotEmpty) {
                      final routineDoc = await FirebaseFirestore.instance
                          .collection('routines')
                          .doc(routineId)
                          .get();
                      if (routineDoc.exists) {
                        final rdata = routineDoc.data() as Map<String, dynamic>;
                        final rp = rdata['id_personaje'] as String?;
                        if (rp != null && rp.isNotEmpty) {
                          final charDoc = await FirebaseFirestore.instance
                              .collection('characters')
                              .doc(rp)
                              .get();
                          if (charDoc.exists) {
                            final cdata =
                                charDoc.data() as Map<String, dynamic>;
                            return (cdata['imageUrl'] as String?) ??
                                (cdata['icon'] as String?);
                          }
                        }
                      }
                    }

                    return null;
                  }(),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return CircleAvatar(
                        backgroundColor: Colors.green.withOpacity(0.2),
                        child: const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }
                    final image = snap.data;
                    if (image != null && image.isNotEmpty) {
                      return SizedBox(
                        width: 48,
                        height: 48,
                        child: buildCharacterIcon(image, size: 48),
                      );
                    }
                    return const CircleAvatar(
                      backgroundColor: Colors.green,
                      child: Icon(Icons.fitness_center, color: Colors.white),
                    );
                  },
                ),
                title: Text(
                  nombreRutina,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(fecha),
                trailing: Text(
                  '+$xp XP',
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.purpleAccent.shade100
                        : Colors.purple,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
