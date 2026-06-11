import 'package:flutter/material.dart';

/// Widget helper para renderizar el icono de un personaje.
/// Si [imagenUrl] comienza con 'http', lo trata como URL y lo carga con Image.network.
/// En caso contrario (emoji u otro), lo muestra como texto.
/// En caso de error al cargar la imagen, muestra un icono de persona.
Widget buildCharacterIcon(String imagenUrl, {double size = 70}) {
  final isUrl = imagenUrl.startsWith('http');
  return Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.blueGrey.withOpacity(0.1),
      shape: BoxShape.circle,
    ),
    child: ClipOval(
      child: isUrl
          ? Image.network(
              imagenUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  Icon(Icons.person, size: size * 0.5),
            )
          : Text(imagenUrl, style: TextStyle(fontSize: size * 0.55)),
    ),
  );
}
