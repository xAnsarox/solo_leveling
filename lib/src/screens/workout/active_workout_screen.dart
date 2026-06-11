import 'package:flutter/material.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'rest_timer_sheet.dart';
import '../../services/xp_calculator.dart';
import 'workout_results_screen.dart';

class ActiveWorkoutScreen extends StatefulWidget {
  final String routineId;
  final String routineName;
  final List<dynamic> exercises;

  const ActiveWorkoutScreen({
    super.key,
    required this.routineId,
    required this.routineName,
    required this.exercises,
  });

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen> {
  int _currentIndex = 0;

  Timer? _timer;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _elapsedSeconds++;
      });
    });
  }

  // Cerramos el timer al salir de la pantalla
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTime(int seconds) {
    final int minutes = seconds ~/ 60;
    final int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  // Método que gestiona el siguiente ejercicio
  Future<void> _handleNextExercise() async {
    bool isLastExercise = _currentIndex == widget.exercises.length - 1;

    //En caso de que no sea el último ejercicio
    if (!isLastExercise) {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Colors.transparent,
        builder: (context) => const RestTimerSheet(initialSeconds: 45),
      );

      if (mounted) {
        setState(() {
          _currentIndex++;
        });
      }

      // Si es el último, terminamos el entrenamiento
    } else {
      _finishWorkout();
    }
  }

  // Lógica para teerminar el entrenamiento
  Future<void> _finishWorkout() async {
    _timer?.cancel();

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (mounted) Navigator.pop(context);
        return;
      }

      final db = FirebaseFirestore.instance;

      var routineDoc = await db
          .collection('routines')
          .doc(widget.routineId)
          .get();
      String characterId = routineDoc.data()?['id_personaje'] ?? 'saitama';
      String routineName =
          (routineDoc.data()?['nombre'] as String?) ?? widget.routineName;

      var userRef = db.collection('users').doc(user.uid);
      var userSnap = await userRef.get();

      // Busca cada uno de los datos relevantes del usuario en la base de datos.
      // Es necesario hacer los null-aware '?' para gestionar los null
      int totalXpActual =
          int.tryParse(userSnap.data()?['totalXp']?.toString() ?? '0') ?? 0;
      int rachaActual =
          int.tryParse(userSnap.data()?['currentStreak']?.toString() ?? '0') ??
          0;
      int nivelGlobalActual =
          int.tryParse(userSnap.data()?['globalLevel']?.toString() ?? '1') ?? 1;

      var affinityRef = userRef.collection('affinities').doc(characterId);
      var affinitySnap = await affinityRef.get();

      // Busca los datos relevantes del personaje de la rutina
      int xpAfinidadActual = 0;
      int nivelMaestriaActual = 1;
      if (affinitySnap.exists) {
        xpAfinidadActual =
            int.tryParse(
              affinitySnap.data()?['xp_afinidad']?.toString() ?? '0',
            ) ??
            0;
        nivelMaestriaActual =
            int.tryParse(
              affinitySnap.data()?['nivel_maestria']?.toString() ?? '1',
            ) ??
            1;
      }

      // Calculo del primer entrenamiento del día
      final today = DateTime.now();
      final todayKey =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      final lastKey = userSnap.data()?['lastWorkoutDate'] as String?;

      final bool isFirstOfDay = lastKey != todayKey;

      int streak;
      if (lastKey == null) {
        streak = 1; // Si no hay último entrenamiento, se setea en 1
      } else if (lastKey == todayKey) {
        streak = rachaActual; // Ya entrenó hoy, no cambia
      } else {
        try {
          // Se compara la fecha actual con la del último entrenamiento para ver si se suma a la racha
          final last = DateTime.parse(lastKey);
          final lastNorm = DateTime(last.year, last.month, last.day);
          final todayNorm = DateTime(today.year, today.month, today.day);
          final diff = todayNorm.difference(lastNorm).inDays;
          streak = diff == 1 ? rachaActual + 1 : 1;
        } catch (_) {
          streak = 1;
        }
      }

      // Calculo de la penalización por repetición
      final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
      final sameRoutineLogs = await db
          .collection('workout_logs')
          .where('id_usuario', isEqualTo: user.uid)
          .where('id_rutina', isEqualTo: widget.routineId)
          .get();
      final int repeatedRoutine = sameRoutineLogs.docs.where((doc) {
        final ts = doc.data()['fecha_hora'];
        if (ts is! Timestamp) return false;
        return ts.toDate().isAfter(sevenDaysAgo);
      }).length;

      // Se calcula la experiencia
      final breakdown = XpCalculator.calculate(
        elapsedSeconds: _elapsedSeconds,
        streak: streak,
        isFirstOfDay: isFirstOfDay,
        repeatedRoutine: repeatedRoutine,
      );
      final int xpGanada = breakdown.total;

      int nuevoTotalXp = totalXpActual + xpGanada;
      int nuevoNivelGlobal = (nuevoTotalXp / 100).floor() + 1;

      int nuevaXpAfinidad = xpAfinidadActual + xpGanada;
      int nuevoNivelMaestria = (nuevaXpAfinidad / 100).floor() + 1;

      // Se actualiza la base de datos con los nuevos valores
      // TODO: Estandarizar las variables de la base de datos
      await userRef.update({
        'totalXp': nuevoTotalXp,
        'globalLevel': nuevoNivelGlobal,
        'currentStreak': streak,
        'lastWorkoutDate': todayKey,
      });

      await affinityRef.set({
        'xp_afinidad': nuevaXpAfinidad,
        'nivel_maestria': nuevoNivelMaestria,
      }, SetOptions(merge: true));

      await db.collection('workout_logs').add({
        'id_usuario': user.uid,
        'id_rutina': widget.routineId,
        'nombre_rutina': routineName,
        'fecha_hora': FieldValue.serverTimestamp(),
        'duracion_real_segundos': _elapsedSeconds,
        'xp_ganada': xpGanada,
      });

      // Cambio a la pantalla de resultados
      if (mounted) Navigator.pop(context);

      bool subeNivelGlobal = nuevoNivelGlobal > nivelGlobalActual;
      bool subeNivelMaestria = nuevoNivelMaestria > nivelMaestriaActual;

      // Se pasan todos los datos a la pantalla de resultados
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => WorkoutResultsScreen(
              breakdown: breakdown,
              routineName: widget.routineName,
              elapsedSeconds: _elapsedSeconds,
              leveledUpGlobal: subeNivelGlobal,
              newGlobalLevel: subeNivelGlobal ? nuevoNivelGlobal : null,
              leveledUpMastery: subeNivelMaestria,
              newMasteryLevel: subeNivelMaestria ? nuevoNivelMaestria : null,
              characterId: characterId,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.exercises.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: const Center(child: Text('No hay ejercicios para cargar.')),
      );
    }

    var currentExercise =
        widget.exercises[_currentIndex] as Map<String, dynamic>;
    String nombre = currentExercise['nombre'] ?? 'Ejercicio';
    int series =
        int.tryParse(currentExercise['series']?.toString() ?? '0') ?? 0;
    int repeticiones =
        int.tryParse(currentExercise['repeticiones']?.toString() ?? '0') ?? 0;
    String descripcion = currentExercise['descripcion'] ?? '';
    String imageUrl =
        currentExercise['url_imagen'] ?? currentExercise['gif_url'] ?? '';
    String unidad = (currentExercise['unidad'] as String?) ?? 'reps';
    final bool isSegundos = unidad == 'segundos';
    final String unitLabel = isSegundos ? 'SEG' : 'REPS';

    bool isLastExercise = _currentIndex == widget.exercises.length - 1;
    double progress = (_currentIndex + 1) / widget.exercises.length;

    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.routineName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: theme.colorScheme.surface,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.close, color: theme.colorScheme.onSurfaceVariant),
            onPressed: _abandonWorkout,
            tooltip: 'Abandonar',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // Barra de progreso
            LinearProgressIndicator(
              value: progress,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
              minHeight: 6,
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 20.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Cronometro
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 20,
                          color: Colors.blue.shade700,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _formatTime(_elapsedSeconds),
                          style: TextStyle(
                            fontSize:
                                24,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Número de ejercicios
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'EJERCICIO ${_currentIndex + 1} DE ${widget.exercises.length}',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Nombre del ejercicio
                    Text(
                      nombre,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Pestaña con la técnica del ejercicio
                    _buildInteractiveThumbnail(
                      context,
                      nombre,
                      descripcion,
                      imageUrl,
                    ),

                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildInfoCard(
                          'SERIES',
                          series.toString(),
                          Icons.repeat,
                        ),
                        const SizedBox(width: 24),
                        _buildInfoCard(
                          unitLabel,
                          repeticiones.toString(),
                          isSegundos
                              ? Icons.timer_outlined
                              : Icons.fitness_center,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // Botón de siguiente ejercicio
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: SizedBox(
            height: 60,
            child: ElevatedButton(
              onPressed:
                  _handleNextExercise,
              style: ElevatedButton.styleFrom(
                backgroundColor: isLastExercise
                    ? Colors.blueGrey.shade900
                    : Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                elevation: 4,
                shadowColor: isLastExercise
                    ? Colors.black45
                    : Colors.blue.withAlpha(128),
              ),
              child: Text(
                isLastExercise
                    ? 'TERMINAR ENTRENAMIENTO'
                    : 'SIGUIENTE EJERCICIO',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
  
  void _showExerciseTutorial(
    BuildContext context,
    String nombre,
    String descripcion,
    String imageUrl,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled:
          true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final theme = Theme.of(context);

        return Container(
          height:
              MediaQuery.of(context).size.height *
              0.7,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurfaceVariant.withAlpha(77),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Text(
                nombre,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),

              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: imageUrl.isNotEmpty
                        ? Image.network(
                            imageUrl,
                            fit: BoxFit.contain,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (context, error, stackTrace) =>
                                _buildImagePlaceholder(),
                          )
                        : _buildImagePlaceholder(),
                  ),
                ),
              ),
              if (descripcion.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'CÓMO HACERLO',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  descripcion,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 60),
              ],
            ],
          ),
        );
      },
    );
  }

  void _abandonWorkout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          '¿Rendirse ahora?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Si abandonas, no ganarás experiencia ni subirás tu racha.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'SEGUIR',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('ABANDONAR', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String title, String value, IconData icon) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      width: 140,
      padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withAlpha(isDark ? 77 : 10),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: isDark ? Colors.blue.shade300 : Colors.blue.shade200,
            size: 32,
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w900,
              color: theme.colorScheme.onSurface,
              height: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 2,
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveThumbnail(
    BuildContext context,
    String nombre,
    String descripcion,
    String imageUrl,
  ) {
    return GestureDetector(
      onTap: () => _showExerciseTutorial(context, nombre, descripcion, imageUrl),

      child: Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.blueGrey.shade50,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.blue.shade100, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withAlpha(26),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        color: Colors.black.withAlpha(77),
                        colorBlendMode: BlendMode.darken,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildImagePlaceholder(),
                      )
                    : _buildImagePlaceholder(),
              ),

              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(217),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.blue,
                  size: 36,
                ),
              ),

              Positioned(
                bottom: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(230),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'VER TÉCNICA',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: Colors.blue,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    final theme = Theme.of(context);
    return Container(
      color: Colors.blueGrey.shade50,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.image_not_supported_outlined,
            size: 50,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'Imagen no disponible',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}