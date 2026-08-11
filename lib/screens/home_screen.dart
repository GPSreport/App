import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import '../models/user_status.dart';
import '../services/api_service.dart';
import '../widgets/status_card.dart';
import '../widgets/location_card.dart';
import '../widgets/auth_drawer.dart';
import '../widgets/report_form.dart';
import '../widgets/info_card.dart';
import 'profile_screen.dart';

/// Pantalla principal de la aplicación ReportApp
/// Rediseñada con shadcn_flutter
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Estado de ubicación
  Position? _currentPosition;
  bool _isLoading = false;
  bool _locationPermissionGranted = false;
  String _statusMessage = "Inicia sesión para crear reportes";
  
  // Estado de imagen
  Uint8List? _selectedImageBytes;
  
  // Controladores
  final TextEditingController _descripcionController = TextEditingController();
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  
  // Estado de autenticación
  bool _isLoggedIn = false;
  bool _isLoggingIn = false;
  String _loggedInUser = "";
  String _loggedInUserEmail = "";
  UserStatus? _userStatusGlobal;
  
  // Tipo de reporte
  String _tipoReporte = "Daños en Planta Urbanisticas";
  
  // Fechas de eventos
  DateTime? _fechaInicioEvento;
  DateTime? _fechaFinEvento;
  
  // Servicio API
  final ApiService _apiService = ApiService();
  
  // Picker para imágenes
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  @override
  void dispose() {
    _descripcionController.dispose();
    _userController.dispose();
    _passController.dispose();
    _apiService.dispose();
    super.dispose();
  }

  // ==================== Permisos ====================
  
  Future<void> _checkPermissions() async {
    final status = await Permission.location.status;
    setState(() {
      _locationPermissionGranted = status.isGranted;
      if (!_locationPermissionGranted) {
        _statusMessage = "Se necesitan permisos de ubicación";
      } else if (!_isLoggedIn) {
        _statusMessage = "Inicia sesión para crear reportes";
      }
    });
  }

  Future<void> _requestPermissions() async {
    final status = await Permission.location.request();
    setState(() {
      _locationPermissionGranted = status.isGranted;
      if (_locationPermissionGranted) {
        _statusMessage = _isLoggedIn 
          ? "Completa los datos y presiona 'Enviar' para crear un reporte"
          : "Inicia sesión para crear reportes";
      } else {
        _statusMessage = "Permisos de ubicación denegados";
      }
    });
  }

  // ==================== Autenticación ====================
  
  Future<void> _performLogin() async {
    final usuario = _userController.text.trim();
    final password = _passController.text.trim();
    
    if (usuario.isEmpty || password.isEmpty) {
      _showToast("Por favor completa usuario y contraseña", isSuccess: false);
      return;
    }

    setState(() => _isLoggingIn = true);

    final response = await _apiService.login(usuario, password);

    if (response.success && response.data['success'] == true) {
      setState(() {
        _isLoggedIn = true;
        _loggedInUser = response.data['usuario'] ?? usuario;
        _loggedInUserEmail = response.data['email'] ?? '';
        _isLoggingIn = false;
      });
      _fetchUserVerificationStatus();
      _passController.clear();
      _showToast("¡Bienvenido $_loggedInUser!", isSuccess: true);
      setState(() {
        _statusMessage = "Completa los datos y presiona 'Enviar' para crear un reporte";
      });
      if (mounted) Navigator.of(context).pop();
    } else {
      setState(() => _isLoggingIn = false);
      _showToast(response.message.isNotEmpty ? response.message : "Error de autenticación", isSuccess: false);
    }
  }

  Future<void> _fetchUserVerificationStatus() async {
    if (_loggedInUserEmail.isEmpty) return;
    final response = await _apiService.getUserStatus(_loggedInUserEmail);
    if (response.success && mounted) {
      setState(() {
        _userStatusGlobal = UserStatus.fromJson(response.data);
      });
    }
  }

  void _performLogout() {
    setState(() {
      _isLoggedIn = false;
      _loggedInUser = "";
      _statusMessage = "Inicia sesión para crear reportes";
      _loggedInUserEmail = "";
    });
    _userController.clear();
    _passController.clear();
    _showToast("Sesión cerrada");
  }

  // ==================== Ubicación ====================
  
  Future<bool> _checkGPSEnabled() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _statusMessage = "GPS deshabilitado. Habilita la ubicación en configuración";
      });
      return false;
    }
    return true;
  }

  Future<void> _getCurrentLocation() async {
    if (!_locationPermissionGranted) {
      await _requestPermissions();
      return;
    }

    if (!await _checkGPSEnabled()) return;

    setState(() {
      _isLoading = true;
      _statusMessage = "Obteniendo ubicación GPS...";
    });

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 10));

      setState(() {
        _currentPosition = position;
        _statusMessage = _isLoggedIn
          ? "Ubicación obtenida. Completa los datos y presiona 'Enviar'"
          : "Ubicación obtenida. Inicia sesión para enviar reportes";
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _statusMessage = "Error al obtener ubicación";
        _isLoading = false;
      });
    }
  }

  // ==================== Imagen ====================
  
  Future<void> _pickImage(ImageSource source) async {
    final ok = await _ensureImagePermission(source);
    if (!ok) return;

    try {
      final picked = await _imagePicker.pickImage(source: source);
      if (picked == null) return;

      // Comprimir imagen
      final compressed = await _compressImage(picked.path);
      if (compressed != null && mounted) {
        setState(() {
          _selectedImageBytes = Uint8List.fromList(compressed);
        });
      }
    } catch (e) {
      _showToast('Error al seleccionar imagen', isSuccess: false);
    }
  }

  Future<List<int>?> _compressImage(String path) async {
    // Placeholder - en producción usar flutter_image_compress
    final bytes = await XFile(path).readAsBytes();
    return bytes;
  }

  Future<bool> _ensureImagePermission(ImageSource source) async {
    try {
      if (source == ImageSource.camera) {
        final status = await Permission.camera.request();
        return status.isGranted;
      } else {
        final status = await Permission.photos.request();
        if (status.isGranted) return true;
        final storage = await Permission.storage.request();
        return storage.isGranted;
      }
    } catch (e) {
      _showToast('Error al solicitar permisos', isSuccess: false);
      return false;
    }
  }

  // ==================== Envío de datos ====================
  
  Future<void> _getLocationAndSendData() async {
    if (!_isLoggedIn) {
      _showToast("Debes iniciar sesión para enviar el reporte", isSuccess: false);
      return;
    }
    
    await _getCurrentLocation();
    if (_currentPosition != null) {
      await _sendDataToServer();
    } else {
      _showToast("No se pudo obtener la ubicación", isSuccess: false);
    }
  }

  Future<void> _sendDataToServer() async {
    if (_currentPosition == null) {
      _showToast("Primero obtén la ubicación GPS", isSuccess: false);
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = "Enviando datos al servidor...";
    });

    try {
      final now = DateTime.now();
      final timestamp = '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}T'
          '${now.hour.toString().padLeft(2, '0')}:'
          '${now.minute.toString().padLeft(2, '0')}:'
          '${now.second.toString().padLeft(2, '0')}';

      final descripcion = _descripcionController.text.trim().isEmpty
          ? "Reporte enviado desde app móvil"
          : _descripcionController.text.trim();

      final data = <String, dynamic>{
        "latitud": _currentPosition!.latitude,
        "longitud": _currentPosition!.longitude,
        "timestamp": timestamp,
        "descripcion": descripcion,
        "tipo_reporte": _tipoReporte,
      };

      // Agregar imagen si existe
      if (_selectedImageBytes != null) {
        data["foto_base64"] = _compressBase64(_selectedImageBytes!);
      }

      // Agregar fechas de evento si aplica
      if (_tipoReporte == 'Eventos Culturales' || _tipoReporte == 'Eventos Deportivos') {
        if (_fechaInicioEvento != null) {
          data['fecha_inicio_evento'] = _formatDateTime(_fechaInicioEvento!);
        }
        if (_fechaFinEvento != null) {
          data['fecha_fin_evento'] = _formatDateTime(_fechaFinEvento!);
        }
      }

      final response = await _apiService.enviarReporte(data);

      if (response.success) {
        setState(() {
          _statusMessage = "¡Datos enviados exitosamente!";
          _isLoading = false;
          _selectedImageBytes = null;
          _descripcionController.clear();
          _fechaInicioEvento = null;
          _fechaFinEvento = null;
        });
        _showToast("Reporte enviado correctamente", isSuccess: true);
      } else {
        throw Exception(response.message.isNotEmpty ? response.message : "Error del servidor");
      }
    } catch (e) {
      setState(() {
        _statusMessage = "Error al enviar datos";
        _isLoading = false;
      });
      _showToast(e.toString().contains('Exception: ') 
          ? e.toString().split('Exception: ')[1] 
          : "Error al enviar datos", isSuccess: false);
    }
  }

  String _compressBase64(Uint8List bytes) {
    // Simple base64 encoding - en producción usar compresión real
    return base64Encode(bytes);
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-'
        '${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')}T'
        '${dt.hour.toString().padLeft(2, '0')}:'
        '${dt.minute.toString().padLeft(2, '0')}:'
        '${dt.second.toString().padLeft(2, '0')}';
  }

  // ==================== UI Helpers ====================
  
  void _showToast(String message, {bool isSuccess = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle : Icons.error,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Flexible(child: Text(message)),
          ],
        ),
        backgroundColor: isSuccess ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _openMapUrl() {
    launchUrl(Uri.parse('${ApiConfig.kApiBaseUrl}/mapa'));
  }

  // ==================== Date Pickers ====================
  
  Future<void> _selectFechaInicio() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _fechaInicioEvento ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    
    if (pickedDate != null && mounted) {
      final pickedTime = await _showSimpleTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_fechaInicioEvento ?? DateTime.now()),
      );
      
      if (pickedTime != null) {
        setState(() {
          _fechaInicioEvento = DateTime(
            pickedDate.year, pickedDate.month, pickedDate.day,
            pickedTime.hour, pickedTime.minute,
          );
          if (_fechaFinEvento != null && _fechaFinEvento!.isBefore(_fechaInicioEvento!)) {
            _fechaFinEvento = null;
            _showToast('La fecha de fin se reinició porque era anterior al inicio');
          }
        });
      }
    }
  }

  Future<void> _selectFechaFin() async {
    if (_fechaInicioEvento == null) {
      _showToast('Primero define la fecha y hora de inicio del evento');
      return;
    }

    final initialBase = _fechaFinEvento ?? _fechaInicioEvento!;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialBase.isBefore(_fechaInicioEvento!) ? _fechaInicioEvento! : initialBase,
      firstDate: _fechaInicioEvento!,
      lastDate: _fechaInicioEvento!.add(const Duration(days: 365)),
    );
    
    if (pickedDate != null && mounted) {
      final pickedTime = await _showSimpleTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initialBase),
      );
      
      if (pickedTime != null) {
        final fechaFin = DateTime(
          pickedDate.year, pickedDate.month, pickedDate.day,
          pickedTime.hour, pickedTime.minute,
        );
        
        if (fechaFin.isBefore(_fechaInicioEvento!)) {
          _showToast('La fecha y hora de fin no pueden ser anteriores al inicio');
          return;
        }
        
        setState(() => _fechaFinEvento = fechaFin);
      }
    }
  }

  /// Selector de hora simple con dropdowns para hora y minuto
  Future<TimeOfDay?> _showSimpleTimePicker({
    required BuildContext context,
    required TimeOfDay initialTime,
  }) async {
    int selectedHour = initialTime.hour;
    // Redondear minuto al múltiplo de 15 más cercano
    int selectedMinute = (initialTime.minute / 15).round() * 15;
    if (selectedMinute >= 60) selectedMinute = 45;
    
    return showDialog<TimeOfDay>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocalState) {
          return AlertDialog(
            title: const Text('Seleccionar Hora'),
            content: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Hora
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Hora'),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 80,
                      child: DropdownButton<int>(
                        value: selectedHour,
                        isExpanded: true,
                        items: List.generate(24, (i) => i)
                            .map((h) => DropdownMenuItem(
                                  value: h,
                                  child: Text(h.toString().padLeft(2, '0')),
                                ))
                            .toList(),
                        onChanged: (v) => setLocalState(() => selectedHour = v!),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(':', style: TextStyle(fontSize: 24)),
                ),
                // Minuto
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Minuto'),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 80,
                      child: DropdownButton<int>(
                        value: selectedMinute,
                        isExpanded: true,
                        items: [0, 15, 30, 45]
                            .map((m) => DropdownMenuItem(
                                  value: m,
                                  child: Text(m.toString().padLeft(2, '0')),
                                ))
                            .toList(),
                        onChanged: (v) => setLocalState(() => selectedMinute = v!),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, TimeOfDay(
                  hour: selectedHour,
                  minute: selectedMinute,
                )),
                child: const Text('Aceptar'),
              ),
            ],
          );
        },
      ),
    );
  }

  // ==================== Build ====================
  
  @override
  Widget build(BuildContext context) {
    return _buildScaffold();
  }

  Widget _buildScaffold() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ReportApp'),
        centerTitle: true,
      ),
      drawer: AuthDrawer(
        isLoggedIn: _isLoggedIn,
        loggedInUser: _loggedInUser,
        loggedInUserEmail: _loggedInUserEmail,
        isLoggingIn: _isLoggingIn,
        isRegistering: false,
        userController: _userController,
        passController: _passController,
        onLogin: _performLogin,
        onLogout: _performLogout,
        onOpenRegister: _openRegisterDialog,
        onOpenRecover: _openRecoverDialog,
        onOpenProfile: () => _openProfileScreen(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tarjeta de estado
            StatusCard.fromMessage(_statusMessage, isLoading: _isLoading),
            
            const SizedBox(height: 16),
            
            // Información de ubicación
            if (_currentPosition != null) ...[
              LocationCard(position: _currentPosition!),
              const SizedBox(height: 20),
            ],
            
            // Botón de permisos
            if (!_locationPermissionGranted) ...[
              ElevatedButton.icon(
                onPressed: _requestPermissions,
                icon: const Icon(Icons.security),
                label: const Text('Solicitar Permisos'),
              ),
              const SizedBox(height: 16),
            ],
            
            // Formulario de reporte
            ReportForm(
              tipoReporte: _tipoReporte,
              selectedImageBytes: _selectedImageBytes,
              fechaInicioEvento: _fechaInicioEvento,
              fechaFinEvento: _fechaFinEvento,
              descripcionController: _descripcionController,
              onTipoReporteChanged: (value) {
                setState(() {
                  _tipoReporte = value;
                  if (_tipoReporte != 'Eventos Culturales' && 
                      _tipoReporte != 'Eventos Deportivos') {
                    _fechaInicioEvento = null;
                    _fechaFinEvento = null;
                  }
                });
              },
              onPickImageCamera: () => _pickImage(ImageSource.camera),
              onPickImageGallery: () => _pickImage(ImageSource.gallery),
              onFechaInicioTap: _selectFechaInicio,
              onFechaFinTap: _selectFechaFin,
            ),
            
            const SizedBox(height: 16),
            
            // Botón de envío
            ElevatedButton.icon(
              onPressed: (_isLoading || !_isLoggedIn) ? null : _getLocationAndSendData,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(_isLoading ? 'Procesando...' : 'Enviar'),
            ),
            if (!_isLoggedIn) ...[
              const SizedBox(height: 8),
              Text(
                'Debes iniciar sesión para habilitar el botón de envío.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
            
            const SizedBox(height: 16),
            
            // Botón mapa
            OutlinedButton.icon(
              onPressed: _openMapUrl,
              icon: const Icon(Icons.map_rounded),
              label: const Text('Ver Mapa en Tiempo Real'),
            ),
            
            const SizedBox(height: 20),
            
            // Info card
            InfoCard(apiUrl: ApiConfig.kApiBaseUrl),
          ],
        ),
      ),
    );
  }

  // ==================== Diálogos ====================
  
  Future<void> _openRegisterDialog() async {
    final nombresController = TextEditingController();
    final telefonoController = TextEditingController();
    final correoController = TextEditingController();
    final usuarioController = TextEditingController();
    final claveController = TextEditingController();
    bool isRegistering = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          return AlertDialog(
            title: const Text('Crear usuario'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nombresController,
                    decoration: const InputDecoration(
                      labelText: 'Nombres',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: telefonoController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: correoController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: usuarioController,
                    decoration: const InputDecoration(
                      labelText: 'Usuario',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: claveController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Contraseña',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancelar'),
              ),
              ElevatedButton.icon(
                onPressed: isRegistering ? null : () async {
                  setLocal(() => isRegistering = true);
                  final response = await _apiService.register(
                    usuario: usuarioController.text.trim(),
                    clave: claveController.text.trim(),
                    nombres: nombresController.text.trim(),
                    telefono: telefonoController.text.trim(),
                    correo: correoController.text.trim(),
                  );
                  setLocal(() => isRegistering = false);
                  
                  if (response.success) {
                    final numero = response.data['numero_usuario'];
                    _showToast('Usuario creado. Nº: ${numero ?? "-"}', isSuccess: true);
                    _userController.text = usuarioController.text.trim();
                    _passController.text = claveController.text.trim();
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  } else {
                    _showToast(response.message.isNotEmpty ? response.message : 'No se pudo crear el usuario', isSuccess: false);
                  }
                },
                icon: isRegistering
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.person_add),
                label: Text(isRegistering ? 'Creando...' : 'Crear'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openRecoverDialog() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    final newPasswordController = TextEditingController();
    bool codeSent = false;
    bool sending = false;
    bool verifying = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          return AlertDialog(
            title: const Text('Recuperar Usuario'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: emailController,
                    enabled: !codeSent && !sending && !verifying,
                    decoration: const InputDecoration(
                      labelText: 'Correo registrado',
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: newPasswordController,
                    enabled: !verifying,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Nueva contraseña',
                      prefixIcon: Icon(Icons.lock_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (codeSent) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: codeController,
                      maxLength: 6,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Código de 6 dígitos',
                        prefixIcon: Icon(Icons.verified_user),
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    codeSent 
                        ? 'Ingresa el código recibido para mostrar tu usuario.'
                        : 'Te enviaremos un código temporal para revelar tu nombre de usuario.',
                    style: TextStyle(color: Theme.of(ctx).colorScheme.onSurfaceVariant, fontSize: 13),
                  ),
                ],
              ),
            ),
            actions: [
              if (!codeSent)
                ElevatedButton(
                  onPressed: sending ? null : () async {
                    setLocal(() => sending = true);
                    final response = await _apiService.recuperarEnviarCodigo(emailController.text.trim());
                    setLocal(() => sending = false);
                    if (response.success) {
                      setLocal(() => codeSent = true);
                      _showToast('Código enviado. Revisa tu correo', isSuccess: true);
                    } else {
                      _showToast(response.message.isNotEmpty ? response.message : 'Error enviando código', isSuccess: false);
                    }
                  },
                  child: sending
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Enviar Código'),
                )
              else
                ElevatedButton(
                  onPressed: verifying ? null : () async {
                    setLocal(() => verifying = true);
                    final response = await _apiService.recuperarVerificar(
                      email: emailController.text.trim(),
                      codigo: codeController.text.trim(),
                      nuevaClave: newPasswordController.text.trim(),
                    );
                    setLocal(() => verifying = false);
                    if (response.success && response.data['usuario'] != null) {
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      setState(() => _userController.text = response.data['usuario']);
                      _showToast('Contraseña actualizada. Usuario: ${response.data['usuario']}', isSuccess: true);
                    } else {
                      _showToast(response.message.isNotEmpty ? response.message : 'No se pudo recuperar', isSuccess: false);
                    }
                  },
                  child: verifying
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Verificar'),
                ),
              TextButton(
                onPressed: (sending || verifying) ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openProfileScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProfileScreen(
          userEmail: _loggedInUserEmail,
          userName: _loggedInUser,
        ),
      ),
    );
  }
}
