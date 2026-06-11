import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/character_icon_builder.dart';
import 'character_detail_screen.dart';

class CharacterCatalogScreen extends StatelessWidget {
  const CharacterCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de Personajes', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        top: false,
        child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('characters').snapshots(),
        builder: (context, snapshot) {

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error al cargar: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('Aún no hay personajes disponibles.'));
          }

          final characters = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: characters.length,
            itemBuilder: (context, index) {
              var data = characters[index].data() as Map<String, dynamic>;
              
              String nombre = data['name'];
              String arquetipo = data['archetype'] ?? 'Sin clase';
              String descripcion = data['description'] ?? 'Sin descripción';
              String imagenUrl = data['imageUrl'] ?? data['icon'] ?? '👤';

              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 16.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
                child: InkWell( // Hace que toda la tarjeta sea un botón clicable
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CharacterDetailScreen(
                          characterId: characters[index].id,
                          name: nombre,
                          description: descripcion,
                          icon: imagenUrl,
                          archetype: arquetipo,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        buildCharacterIcon(imagenUrl),
                        const SizedBox(width: 16),
                        
                        // Información
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(nombre, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _getColorPorArquetipo(arquetipo),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  arquetipo.toUpperCase(), 
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                descripcion,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurfaceVariant)
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      ),
    );
  }

  Color _getColorPorArquetipo(String arquetipo) {
    switch (arquetipo.toLowerCase()) {
      case 'fuerza': return Colors.red;
      case 'cardio': return Colors.blue;
      case 'flexibilidad': return Colors.green;
      default: return Colors.orange;
    }
  }
}