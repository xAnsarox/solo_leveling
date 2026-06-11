import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../home/home_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  // Validación en caso de que el nombre de usuario esté vacío
  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Introduce un nombre de usuario.';
    }
    return null;
  }

  // Validación en caso de que el email esté vacío o no tenga un formato válido
  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Introduce tu correo electrónico.';
    if (!email.contains('@') || !email.contains('.')) {
      return 'El formato del correo no es válido.';
    }
    return null;
  }

  // Validación de contraseña
  String? _validatePassword(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Introduce una contraseña.';
    if (password.length < 8) return 'Debe tener al menos 8 caracteres.';
    if (!RegExp(r'[A-Z]').hasMatch(password))
      return 'Debe incluir una letra mayúscula.';
    if (!RegExp(r'[a-z]').hasMatch(password))
      return 'Debe incluir una letra minúscula.';
    if (!RegExp(r'\d').hasMatch(password)) return 'Debe incluir un número.';
    return null;
  }

  // Validación de confirmación de contraseña
  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Confirma la contraseña.';
    }
    if (value != _passwordController.text) {
      return 'Las contraseñas no coinciden.';
    }
    return null;
  }

  Future<void> _register() async {
    final auth = FirebaseAuth.instance;
    final db = FirebaseFirestore.instance;
    final formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    setState(() => _isLoading = true);

    // Pilla el email y la contraseña introducidos por el usuario y usa el método de FirebaseAuth para crear la cuenta.
    try {
      final userCredential = await auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final uid = userCredential.user?.uid;
      if (uid == null) {
        throw FirebaseAuthException(
          code: 'unknown',
          message: 'No se recibió el usuario tras el registro.',
        );
      }
      // Añadimos el usuario a users en Firestore
      await db.collection('users').doc(uid).set({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'globalLevel': 1,
        'totalXp': 0,
        'currentStreak': 0,
        'photoUrl': '',
      });

      if (mounted) {
        String name = _nameController.text.trim();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bienvenido, $name'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      String mensajeError = 'Ha ocurrido un error al crear la cuenta.';

      // Diferentes errores de las validaciones
      if (e.code == 'weak-password') {
        mensajeError = 'La contraseña es demasiado débil.';
      } else if (e.code == 'email-already-in-use') {
        mensajeError = 'Ya existe una cuenta con este correo electrónico.';
      } else if (e.code == 'invalid-email') {
        mensajeError = 'El formato del correo electrónico no es válido.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(mensajeError), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Crear Cuenta")),
      body: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUnfocus,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.person_add, size: 80, color: Colors.blue),

                  const SizedBox(height: 40),

                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction
                        .next, // Pasa al siguiente campo al pulsar "siguiente" en el teclado
                    validator: _validateName,
                    decoration: const InputDecoration(
                      labelText: "Nombre de usuario",
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType
                        .emailAddress, // Cambia el teclado a uno para emails
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    validator: _validateEmail,
                    decoration: const InputDecoration(
                      labelText: "Correo electrónico",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    validator: _validatePassword,
                    decoration: const InputDecoration(
                      labelText: "Contraseña",
                      helperText:
                          "Mín. 8 caracteres, mayúscula, minúscula y número",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    validator: _validateConfirmPassword,
                    onFieldSubmitted: (_) => _register(),
                    decoration: const InputDecoration(
                      labelText: "Confirmar contraseña",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _register,
                      child: _isLoading
                          ? const CircularProgressIndicator()
                          : const Text(
                              "REGISTRARSE",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
