import 'dart:io'; // Necesario para manejar archivos locales
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/character_icon_builder.dart';
import '../auth/login_screen.dart';
import '../workout/character_catalog_screen.dart';
import '../workout/character_detail_screen.dart';
import '../stats/stats_screen.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('¿Cerrar sesión?'),
          content: const Text('¿Estás seguro de que quieres cerrar sesión?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Salir'),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true) {
      await _logout(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.logout),
          onPressed: () => _confirmLogout(context),
          tooltip: 'Cerrar sesión',
        ),
        title: const Text(
          'Solo Leveling',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const StatsScreen()),
              );
            },
            tooltip: 'Estadísticas',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
            tooltip: 'Ajustes',
          ),
        ],
      ),

      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return const Center(child: Text('Error: Perfil no encontrado.'));
          }

          var userData = userSnapshot.data!.data() as Map<String, dynamic>;
          String name = userData['name'] ?? 'Héroe';
          int level = userData['globalLevel'] ?? 1;
          int xp = int.tryParse(userData['totalXp']?.toString() ?? '0') ?? 0;
          int streak = userData['currentStreak'] ?? 0;
          String photoUrl = userData['photoUrl'] ?? '';

          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 24.0, bottom: 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Tarjeta de perfil
                  _buildUserProfileCard(
                    context,
                    name,
                    level,
                    xp,
                    streak,
                    photoUrl,
                  ),

                  const SizedBox(height: 16),

                  // Afinidades
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Afinidades',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const CharacterCatalogScreen(),
                              ),
                            );
                          },
                          child: const Text(
                            'Catálogo de Personajes',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Contenedor fijo que permite hacer scroll vertical en su interior
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('characters')
                          .snapshots(),
                      builder: (context, charSnapshot) {
                        if (!charSnapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          itemCount: charSnapshot.data!.docs.length,
                          itemBuilder: (context, index) {
                            var charData =
                                charSnapshot.data!.docs[index].data()
                                    as Map<String, dynamic>;
                            String charId = charSnapshot.data!.docs[index].id;
                            String charName = charData['name'] ?? 'Héroe';
                            String charIcon =
                                charData['imageUrl'] ??
                                charData['icon'] ??
                                '👤';
                            String charDesc =
                                charData['description'] ?? 'Sin descripción';
                            String charArch = charData['archetype'] ?? 'Fuerza';

                            return StreamBuilder<DocumentSnapshot>(
                              stream: FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(user?.uid)
                                  .collection('affinities')
                                  .doc(charId)
                                  .snapshots(),
                              builder: (context, affinitySnapshot) {
                                int affinityXp = 0;
                                int masteryLevel = 1;

                                if (affinitySnapshot.hasData &&
                                    affinitySnapshot.data!.exists) {
                                  var afData =
                                      affinitySnapshot.data!.data()
                                          as Map<String, dynamic>;
                                  affinityXp =
                                      int.tryParse(
                                        afData['xp_afinidad']?.toString() ??
                                            '0',
                                      ) ??
                                      0;
                                  masteryLevel =
                                      int.tryParse(
                                        afData['nivel_maestria']?.toString() ??
                                            '1',
                                      ) ??
                                      1;
                                }
                                return _buildMasteryBar(
                                  context: context,
                                  name: charName,
                                  icon: charIcon,
                                  archetype: charArch,
                                  level: masteryLevel,
                                  currentXp: affinityXp,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            CharacterDetailScreen(
                                              characterId: charId,
                                              name: charName,
                                              description: charDesc,
                                              icon: charIcon,
                                              archetype: charArch,
                                            ),
                                      ),
                                    );
                                  },
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // --- WIDGETS ---

  // Card de perfil
  Widget _buildUserProfileCard(
    BuildContext context,
    String name,
    int level,
    int currentXp,
    int streak,
    String photoUrl,
  ) {
    int xpRequiredForNextLevel = level * 100;
    double progress = currentXp / xpRequiredForNextLevel;
    if (progress > 1.0) progress = 1.0;

    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.onSurfaceVariant.withOpacity(
            theme.brightness == Brightness.dark ? 0.14 : 0.06,
          ),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(
              theme.brightness == Brightness.dark ? 0.4 : 0.06,
            ),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _showProfileMenu(
            // Llamada al metodo de edición de foto
            context,
            photoUrl,
          ),
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: Colors.blue.shade100,
                      backgroundImage: photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      child: photoUrl.isEmpty // Reemplazamos el avatar por la inicial del nombre si no hay foto
                          ? Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'U',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade900,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 20),
                    // Nombre
                    Expanded( 
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Racha
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Text(
                            '$streak',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Colors.orange.shade800,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.local_fire_department,
                            color: Colors.orange.shade800,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                Divider(height: 1, thickness: 1, color: theme.dividerColor),
                const SizedBox(height: 20),

                // Segundo row, con nivel global y barra de progreso
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'NIVEL GLOBAL $level',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.onSurfaceVariant,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '$currentXp / $xpRequiredForNextLevel XP',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 18,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.blue,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Cards de personajes
  Widget _buildMasteryBar({
    required BuildContext context,
    required String name,
    required String icon,
    required String archetype,
    required int level,
    required int currentXp,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    int displayLevel = (currentXp == 0) ? 0 : level;
    int xpRequired = level * 100;
    double progress = (displayLevel == 0) ? 0.0 : (currentXp / xpRequired);
    if (progress > 1.0) progress = 1.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.onSurfaceVariant.withOpacity(
            theme.brightness == Brightness.dark ? 0.14 : 0.06,
          ),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(
              theme.brightness == Brightness.dark ? 0.4 : 0.06,
            ),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildCharacterIcon(icon),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _getColorPorArquetipo(
                                archetype,
                              ).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: _getColorPorArquetipo(
                                  archetype,
                                ).withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              archetype.toUpperCase(),
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: _getColorPorArquetipo(archetype),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: displayLevel == 0
                            ? Colors.grey.shade100
                            : Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Nv. $displayLevel',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: displayLevel == 0
                              ? Colors.grey.shade600
                              : Colors.blue.shade700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      displayLevel == 0 ? '¡Empieza a entrenar!' : 'Progreso',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '$currentXp / $xpRequired XP',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: displayLevel == 0 ? Colors.grey : Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      displayLevel == 0 ? Colors.grey : Colors.blue,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Widget encargado de construir el icono del personaje, con soporte para emojis o URLs de imagen
  Widget _buildCharacterIcon(String imagenUrl) {
    return buildCharacterIcon(imagenUrl);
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

  void _showProfileMenu(BuildContext context, String photoUrl) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              right: 16.0,
              bottom: 24.0,
              top: 16.0,
            ),
            child: Wrap(
              children: [
                ListTile(
                  leading: const Icon(Icons.visibility),
                  title: const Text('Ver foto de perfil'),
                  onTap: () {
                    if (photoUrl.isNotEmpty) {
                      Navigator.pop(context);
                      _viewProfilePicture(context, photoUrl);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Aún no tienes foto de perfil. ¡Anímate a subir una!',
                          ),
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera),
                  title: const Text('Cambiar foto de perfil'),
                  onTap: () {
                    Navigator.pop(context);
                    _uploadProfilePicture(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _uploadProfilePicture(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No estás autenticado'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    bool dialogShown = false;
    try {

      // Abrimos la galería
      final picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality:
            50, // Comprimos la imagen para no saturar la base de datos
      );

      // Si el usuario cierra la galería sin elegir foto, cancelamos
      if (pickedFile == null) return;

      if (context.mounted) {
        dialogShown = true;
        showDialog(
          context: context,
          barrierDismissible:
              false,
          builder: (context) =>
              const Center(child: CircularProgressIndicator()),
        );
      }

      final File imageFile = File(pickedFile.path);
      final String uid = user.uid;

      // La subimos a la carpeta de Firebase
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_pictures')
          .child('$uid.jpg');
      await storageRef.putFile(imageFile);

      // Se la asignamos al usuario
      final String downloadUrl = await storageRef.getDownloadURL();
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'photoUrl': downloadUrl,
      });

      if (context.mounted) {
        Navigator.pop(context); 
        dialogShown = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto actualizada con éxito')),
        );
      }
    } catch (e) {
      debugPrint('Profile upload error: $e');
      if (context.mounted) {
        if (dialogShown) Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al subir la imagen: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _viewProfilePicture(BuildContext context, String photoUrl) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: Stack(
            alignment: Alignment.center,
            children: [
              InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    photoUrl,
                    fit: BoxFit.contain,
                    // Mientras la imagen descarga de internet, mostramos un círculo de carga
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const SizedBox(
                        height: 200,
                        child: Center(
                          child: CircularProgressIndicator(color: Colors.white),
                        ),
                      );
                    },
                  ),
                ),
              ),

              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  icon: const Icon(Icons.cancel, color: Colors.white, size: 36),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
