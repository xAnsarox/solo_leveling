import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  final String iconUrl;

  const AboutScreen({super.key, this.iconUrl = _defaultIconUrl});

  static const String _appVersion = '0.1.0';
  static const String _defaultIconUrl =
      'https://firebasestorage.googleapis.com/v0/b/fitaku.firebasestorage.app/o/logo_sololeveling-removebg-preview.png?alt=media&token=0b65e5ac-9331-440c-a164-53fbe0de3323';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Acerca de',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          children: [
            Image.network(
              'https://firebasestorage.googleapis.com/v0/b/fitaku.firebasestorage.app/o/logo_sololeveling-removebg-preview.png?alt=media&token=0b65e5ac-9331-440c-a164-53fbe0de3323',
              height: 100,
            ),
            const SizedBox(height: 16),
            const Center(
              child: Text(
                'Solo Leveling',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                'Versión $_appVersion',
                style: TextStyle(
                  fontSize: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 32),
            _section(
              context,
              title: 'Qué es Solo Leveling',
              body:
                  'Solo Leveling convierte tus entrenamientos en una aventura. Eliges un personaje, sigues sus rutinas, ganas XP y subes de nivel mientras desarrollas el hábito del ejercicio diario.',
            ),
            const SizedBox(height: 24),
            _section(
              context,
              title: 'Cómo funciona la experiencia',
              body:
                  'Cada entrenamiento otorga XP en función de su duración, tu racha de días consecutivos y si es tu primer entrenamiento del día. Repetir la misma rutina varias veces en una semana reduce la XP para fomentar la variedad.',
            ),
            const SizedBox(height: 24),
            _section(
              context,
              title: 'Privacidad',
              body:
                  'Tus datos (perfil, progreso y registro de entrenamientos) se almacenan en Firebase. Puedes eliminar tu cuenta y todos los datos asociados desde Ajustes.',
            ),
            const SizedBox(height: 32),
            Center(
              child: Text(
                '© ${DateTime.now().year} Solo Leveling App. Todos los derechos reservados.',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Text(body, style: const TextStyle(fontSize: 14, height: 1.5)),
      ],
    );
  }
}
