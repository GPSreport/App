import 'package:flutter/material.dart';

/// Drawer de autenticación que muestra formularios de login, registro y recuperación
/// Usa el sistema de diseño shadcn_flutter
class AuthDrawer extends StatelessWidget {
  final bool isLoggedIn;
  final String loggedInUser;
  final String loggedInUserEmail;
  final bool isLoggingIn;
  final bool isRegistering;
  final TextEditingController userController;
  final TextEditingController passController;
  final VoidCallback onLogin;
  final VoidCallback onLogout;
  final VoidCallback onOpenRegister;
  final VoidCallback onOpenRecover;
  final VoidCallback onOpenProfile;

  const AuthDrawer({
    super.key,
    required this.isLoggedIn,
    required this.loggedInUser,
    required this.loggedInUserEmail,
    required this.isLoggingIn,
    required this.isRegistering,
    required this.userController,
    required this.passController,
    required this.onLogin,
    required this.onLogout,
    required this.onOpenRegister,
    required this.onOpenRecover,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Drawer(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        children: [
          if (!isLoggedIn) ...[
            _buildLoginForm(context, theme),
          ] else ...[
            _buildLoggedInView(context, theme),
          ],
        ],
      ),
    );
  }

  Widget _buildLoginForm(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Iniciar Sesión',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: userController,
          decoration: const InputDecoration(
            labelText: 'Usuario',
            prefixIcon: Icon(Icons.person),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: passController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Contraseña',
            prefixIcon: Icon(Icons.lock),
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: isLoggingIn ? null : onLogin,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: isLoggingIn
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Entrar'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: onOpenRegister,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text('Crear usuario'),
        ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: onOpenRecover,
            child: Text(
              'Recuperar Usuario',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoggedInView(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.account_circle,
          size: 64,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          '¡Hola $loggedInUser!',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Sesión activa',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: () {
            Navigator.of(context).pop();
            onOpenProfile();
          },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          icon: const Icon(Icons.person),
          label: const Text('Mi Perfil'),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: onLogout,
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          icon: const Icon(Icons.logout),
          label: const Text('Cerrar Sesión'),
        ),
      ],
    );
  }
}
