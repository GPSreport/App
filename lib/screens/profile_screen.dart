import 'package:flutter/material.dart';
import '../models/user_status.dart';
import '../services/api_service.dart';

/// Pantalla de perfil de usuario
/// Rediseñada con shadcn_flutter
class ProfileScreen extends StatefulWidget {
  final String userEmail;
  final String userName;

  const ProfileScreen({
    super.key,
    required this.userEmail,
    required this.userName,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with WidgetsBindingObserver {
  UserStatus? _userStatus;
  bool _isLoading = true;
  bool _isSendingCode = false;
  bool _isVerifyingCode = false;
  final TextEditingController _codeController = TextEditingController();
  int _resumeTick = 0;
  
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserStatus();
  }

  @override
  void dispose() {
    _codeController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _apiService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _resumeTick++);
        }
      });
    }
  }

  Future<void> _loadUserStatus() async {
    setState(() => _isLoading = true);
    
    final response = await _apiService.getUserStatus(widget.userEmail);
    
    if (mounted) {
      if (response.success) {
        setState(() {
          _userStatus = UserStatus.fromJson(response.data);
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
        _showErrorSnackBar('Error al cargar estado del usuario');
      }
    }
  }

  Future<void> _sendVerificationCode() async {
    setState(() => _isSendingCode = true);
    
    final response = await _apiService.enviarCodigo(widget.userEmail);
    
    setState(() => _isSendingCode = false);
    
    if (mounted) {
      if (response.success) {
        _showSuccessSnackBar('Código enviado a tu email. Expira en 15 minutos.');
      } else {
        _showErrorSnackBar(response.message.isNotEmpty ? response.message : 'Error enviando código');
      }
    }
  }

  Future<void> _verifyCode() async {
    final codigo = _codeController.text.trim();
    
    if (codigo.length != 6 || !RegExp(r'^\d{6}$').hasMatch(codigo)) {
      _showErrorSnackBar('Ingresa un código válido de 6 dígitos');
      return;
    }

    setState(() => _isVerifyingCode = true);
    
    final response = await _apiService.verificarCodigo(codigo);
    
    setState(() => _isVerifyingCode = false);
    
    if (mounted) {
      if (response.success) {
        _showSuccessSnackBar('¡Cuenta verificada exitosamente!');
        _codeController.clear();
        await _loadUserStatus();
      } else {
        _showErrorSnackBar(response.message.isNotEmpty ? response.message : 'Error verificando código');
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFDC2626),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF16A34A),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil de Usuario'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              key: ValueKey('profile_scroll_$_resumeTick'),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Información del usuario
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Información Personal',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildInfoRow('Nombre:', _userStatus?.nombre ?? 'N/A'),
                          const SizedBox(height: 8),
                          _buildInfoRow('Email:', _userStatus?.email ?? 'N/A'),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Estado de verificación
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Estado de Verificación',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                _userStatus?.verificado == true
                                    ? Icons.verified_user
                                    : Icons.warning,
                                color: _userStatus?.verificado == true
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFFEA580C),
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _userStatus?.estadoTexto ?? 'Cargando...',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: _userStatus?.verificado == true
                                        ? const Color(0xFF16A34A)
                                        : const Color(0xFFEA580C),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Sección de verificación si no está verificado
                  if (_userStatus?.verificado != true) ...[
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Verificar Cuenta',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Para activar todas las funciones de la aplicación, necesitas verificar tu cuenta con el código de 6 dígitos que te enviaremos por email.',
                            ),
                            const SizedBox(height: 16),
                            
                            // Botón para enviar código
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _isSendingCode ? null : _sendVerificationCode,
                                icon: _isSendingCode
                                    ? const SizedBox(
                                        width: 16, height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.email),
                                label: Text(_isSendingCode ? 'Enviando...' : 'Enviar código de verificación'),
                              ),
                            ),
                            
                            const SizedBox(height: 16),
                            
                            // Campo para ingresar código
                            TextField(
                              controller: _codeController,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              decoration: const InputDecoration(
                                labelText: 'Código de verificación',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.verified_user),
                              ),
                            ),
                            
                            const SizedBox(height: 16),
                            
                            // Botón para verificar código
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _isVerifyingCode ? null : _verifyCode,
                                icon: _isVerifyingCode
                                    ? const SizedBox(
                                        width: 16, height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.check_circle),
                                label: Text(_isVerifyingCode ? 'Verificando...' : 'Verificar código'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        Expanded(
          child: Text(value),
        ),
      ],
    );
  }
}
