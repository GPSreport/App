import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'dart:typed_data';
import 'package:url_launcher/url_launcher.dart';

// URLs de la API
const String kApiUrl = "http://3.148.29.34/reportes/";
const String kLoginUrl = "http://3.148.29.34/login";
const String kRegisterUrl = "http://3.148.29.34/usuarios/crear";

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ReportApp',
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'CO'),
        Locale('es', ''),
      ],
      locale: const Locale('es', 'CO'),
      theme: ThemeData(
        primarySwatch: Colors.red,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const GPSReporterScreen(),
    );
  }
}

class GPSReporterScreen extends StatefulWidget {
  const GPSReporterScreen({super.key});

  @override
  State<GPSReporterScreen> createState() => _GPSReporterScreenState();
}

// Modelo para el estado del usuario
class UserStatus {
  final String nombre;
  final String email;
  final bool verificado;
  final String estadoTexto;

  UserStatus({
    required this.nombre,
    required this.email,
    required this.verificado,
    required this.estadoTexto,
  });

  factory UserStatus.fromJson(Map<String, dynamic> json) {
    return UserStatus(
      nombre: json['nombre'],
      email: json['email'],
      verificado: json['verificado'],
      estadoTexto: json['estado_texto'],
    );
  }
}

class _GPSReporterScreenState extends State<GPSReporterScreen> {
  // Variables de estado
  Position? _currentPosition;
  bool _isLoading = false;
  bool _locationPermissionGranted = false;
  String _statusMessage = "Inicia sesión para crear reportes";
  Uint8List? _selectedImageBytes; // imagen seleccionada (comprimida) - OBLIGATORIA
  final TextEditingController _descripcionController = TextEditingController();
  String _tipoReporte = "Daños en Planta Urbanisticas"; // Tipo de reporte seleccionado
  
  // Variables para fechas de eventos
  DateTime? _fechaInicioEvento;
  DateTime? _fechaFinEvento;
  
  // Overlay para mensajes emergentes sobre el Drawer
  OverlayEntry? _overlayEntry;
  
  // Si usas un emulador o una IP local, actualiza este valor según corresponda.
  
  // Controladores para login
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  
  // Estado de autenticación
  bool _isLoggedIn = false;
  bool _isLoggingIn = false;
  bool _isRegistering = false;
  String _loggedInUser = "";
  String _loggedInUserEmail = "";
  UserStatus? _userStatusGlobal; // estado verificación del usuario logueado
  
  // Función para obtener el icono y color según el tipo de mensaje
  Map<String, dynamic> _getStatusIconAndColor() {
    if (_statusMessage.contains("exitosamente") || _statusMessage.contains("Ubicación obtenida")) {
      return {
        'icon': Icons.check_circle_rounded,
        'color': Colors.green.shade600,
        'bgColor': Colors.green.withValues(alpha: 0.1),
        'isLoading': false,
      };
    } else if (_statusMessage.contains("Error") || _statusMessage.contains("denegados") || _statusMessage.contains("deshabilitado")) {
      return {
        'icon': Icons.error_rounded,
        'color': Colors.red.shade600,
        'bgColor': Colors.red.withValues(alpha: 0.1),
        'isLoading': false,
      };
    } else if (_statusMessage.contains("Enviando") || _statusMessage.contains("Obteniendo")) {
      return {
        'icon': Icons.sync_rounded,
        'color': Colors.blue.shade600,
        'bgColor': Colors.blue.withValues(alpha: 0.1),
        'isLoading': true,
      };
    } else if (_statusMessage.contains("Permisos concedidos") || _statusMessage.contains("Obtener Ubicación")) {
      return {
        'icon': Icons.location_on_rounded,
        'color': Colors.orange.shade600,
        'bgColor': Colors.orange.withValues(alpha: 0.1),
        'isLoading': false,
      };
    } else if (_statusMessage.contains("permisos") || _statusMessage.contains("necesitan")) {
      return {
        'icon': Icons.shield_rounded,
        'color': Colors.amber.shade700,
        'bgColor': Colors.amber.withValues(alpha: 0.1),
        'isLoading': false,
      };
    } else if (_statusMessage.contains("GPS") && _statusMessage.contains("deshabilitado")) {
      return {
        'icon': Icons.gps_off_rounded,
        'color': Colors.red.shade600,
        'bgColor': Colors.red.withValues(alpha: 0.1),
        'isLoading': false,
      };
    } else {
      return {
        'icon': Icons.info_rounded,
        'color': Colors.purple.shade600,
        'bgColor': Colors.purple.withValues(alpha: 0.1),
        'isLoading': false,
      };
    }
  }

  // Widget helper para mostrar datos de ubicación
  Widget _buildLocationDataItem(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: Colors.grey.shade700,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  // Widget helper para mostrar elementos de información
  Widget _buildInfoItem(IconData icon, String text) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: Colors.grey.shade600,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '• $text',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
        ),
      ],
    );
  }
  
  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  @override
  void dispose() {
    // Limpiar overlay si quedara activo
    _overlayEntry?.remove();
    _overlayEntry = null;
    super.dispose();
  }

  // Verificar permisos de ubicación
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

  // Función de login
  Future<void> _performLogin() async {
    final usuario = _userController.text.trim();
    final password = _passController.text.trim();
    
    if (usuario.isEmpty || password.isEmpty) {
      _showMessage("Por favor completa usuario y contraseña");
      return;
    }

    setState(() {
      _isLoggingIn = true;
    });

    try {
      final loginData = {
        "usuario": usuario,
        "clave": password,  // Cambiado de "password" a "clave" para coincidir con el backend
      };

      final response = await http.post(
        Uri.parse(kLoginUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(loginData),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        // Parsear respuesta JSON
        final responseData = jsonDecode(response.body);
        
        if (responseData['success'] == true) {
          // Login exitoso
          setState(() {
            _isLoggedIn = true;
            _loggedInUser = responseData['usuario'] ?? usuario;
            _loggedInUserEmail = responseData['email'] ?? '';
            _isLoggingIn = false;
          });
          // Cargar estado de verificación en segundo plano
          _fetchUserVerificationStatus();
          
          // Limpiar campos de contraseña por seguridad
          _passController.clear();
          
          if (mounted) {
            _showMessage("¡Bienvenido $_loggedInUser!", isSuccess: true);
            setState(() {
              _statusMessage = "Completa los datos y presiona 'Enviar' para crear un reporte";
            });
            Navigator.of(context).pop(); // Cerrar drawer
          }
        } else {
          // Login fallido según respuesta del servidor
          setState(() {
            _isLoggingIn = false;
          });
          if (mounted) {
            _showMessage(responseData['message'] ?? "Error de autenticación");
          }
        }
      } else if (response.statusCode == 401) {
        // Credenciales incorrectas o cuenta no verificada
        setState(() {
          _isLoggingIn = false;
        });
        if (mounted) {
          try {
            final errorData = jsonDecode(response.body);
            final errorMessage = errorData['detail'] ?? "Usuario o contraseña incorrectos";
            
            if (errorMessage.contains("no verificada")) {
              _showVerificationDialog(usuario, password);
            } else {
              _showMessage(errorMessage);
            }
          } catch (e) {
            _showMessage("Usuario o contraseña incorrectos");
          }
        }
      } else if (response.statusCode == 400) {
        // Error de validación
        setState(() {
          _isLoggingIn = false;
        });
        if (mounted) {
          _showMessage("Datos de login inválidos");
        }
      } else {
        // Otros errores del servidor
        setState(() {
          _isLoggingIn = false;
        });
        if (mounted) {
          _showMessage("Error del servidor: ${response.statusCode}");
        }
      }
    } catch (e) {
      setState(() {
        _isLoggingIn = false;
      });
      if (mounted) {
        if (e.toString().contains('TimeoutException')) {
          _showMessage("Tiempo de espera agotado. Verifica tu conexión.");
        } else {
          _showMessage("Error de conexión. Verifica tu red.");
        }
      }
      debugPrint("Error de login: $e");
    }
  }

  Future<void> _fetchUserVerificationStatus() async {
    if (_loggedInUserEmail.isEmpty) return;
    try {
      final resp = await http.get(
        Uri.parse('${kApiUrl.replaceAll('/reportes/', '')}/usuario-estado/$_loggedInUserEmail'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (mounted) {
          setState(() {
            _userStatusGlobal = UserStatus.fromJson(data);
          });
        }
      }
    } catch (_) {
      // ignorar errores silenciosamente
    }
  }

  // Función de logout
  void _performLogout() {
    setState(() {
      _isLoggedIn = false;
      _loggedInUser = "";
      _statusMessage = "Inicia sesión para crear reportes";
      _loggedInUserEmail = "";
    });
    _userController.clear();
    _passController.clear();
    _showMessage("Sesión cerrada");
  }

  // Mostrar diálogo para cuenta no verificada
  Future<void> _showVerificationDialog(String usuario, String password) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.email_outlined, color: Colors.orange),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Cuenta no verificada',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tu cuenta aún no ha sido verificada. Necesitas verificar tu correo electrónico para poder iniciar sesión.',
                ),
                const SizedBox(height: 16),
                const Text(
                  '💡 Nuevo sistema de verificación:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text('• Te enviaremos un código de 6 dígitos por email'),
                const Text('• El código expira en 15 minutos'),
                const Text('• Podrás verificar tu cuenta desde tu perfil'),
                const SizedBox(height: 8),
                const Text('• También revisa tu bandeja de spam'),
              ],
            ),
          ),
          actions: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      await _resendVerificationEmail(usuario, password);
                    },
                    icon: const Icon(Icons.security),
                    label: const Text('Enviar código de verificación'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.black,
                    ),
                    child: const Text('Entendido'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  // Obtener email del usuario desde el backend
  Future<String?> _getUserEmail(String usuario, String password) async {
    try {
      final payload = {
        'usuario': usuario,
        'clave': password,
      };

      final response = await http.post(
        Uri.parse(kLoginUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data['email'];
        }
      } else if (response.statusCode == 403) {
        // Usuario no verificado, pero podemos obtener el email
        final data = jsonDecode(response.body);
        if (data['detail'] is Map && data['detail']['email'] != null) {
          return data['detail']['email'];
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Enviar código de verificación usando el nuevo endpoint
  Future<void> _sendVerificationCode(String usuario, String password) async {
    try {
      // Primero obtener el email del usuario
      final email = await _getUserEmail(usuario, password);
      
      if (email == null) {
        _showMessage('Error al obtener información del usuario');
        return;
      }

      final payload = {'email': email};

      final response = await http.post(
        Uri.parse('${kApiUrl.replaceAll('/reportes/', '')}/enviar-codigo'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        _showMessage('Código de verificación enviado a tu email. Expira en 15 minutos.', isSuccess: true);
      } else {
        final error = jsonDecode(response.body);
        _showMessage(error['detail'] ?? 'Error enviando código de verificación');
      }
    } catch (e) {
      _showMessage('Error de conexión al enviar código');
    }
  }

  // Reenviar correo de verificación (método legacy)
  Future<void> _resendVerificationEmail(String usuario, String password) async {
    // Usar el nuevo método de código de 6 dígitos
    await _sendVerificationCode(usuario, password);
  }

  // Mostrar diálogo para crear usuario
  Future<void> _openRegisterDialog() async {
    final nombresController = TextEditingController();
    final telefonoController = TextEditingController();
    final correoController = TextEditingController();
    final usuarioController = TextEditingController();
    final claveController = TextEditingController();

    await showDialog(
      context: context,
      barrierDismissible: !_isRegistering,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocalState) {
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
                        prefixIcon: Icon(Icons.email, color: Colors.black),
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
                  onPressed: _isRegistering ? null : () { Navigator.of(ctx).pop(); },
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton.icon(
                  onPressed: _isRegistering
                      ? null
                      : () async {
                          setLocalState(() { _isRegistering = true; });
                          await _registerUser(
                            nombresController.text.trim(),
                            telefonoController.text.trim(),
                            correoController.text.trim(),
                            usuarioController.text.trim(),
                            claveController.text.trim(),
                          );
                          if (mounted) {
                            setLocalState(() { _isRegistering = false; });
                          }
                        },
                  icon: _isRegistering
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.person_add),
                  label: Text(_isRegistering ? 'Creando...' : 'Crear'),
                  style: ElevatedButton.styleFrom(
                    foregroundColor: Colors.black,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _registerUser(String nombres, String telefono, String correo, String usuario, String clave) async {
    if (nombres.isEmpty || telefono.isEmpty || correo.isEmpty || usuario.isEmpty || clave.isEmpty) {
      _showMessage('Completa todos los campos');
      return;
    }
    
    // Validar formato de correo electrónico
    if (!_isValidEmail(correo)) {
      _showMessage('Ingresa un correo electrónico válido');
      return;
    }
    try {
      final payload = {
        'usuario': usuario,
        'clave': clave,
        'nombres': nombres,
        'telefono': telefono,
        'correo': correo,
      };
      final resp = await http
          .post(
            Uri.parse(kRegisterUrl),
            headers: { 'Content-Type': 'application/json' },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final numero = data['numero_usuario'];
        _showMessage('Usuario creado. Nº: ${numero ?? '-'}', isSuccess: true);
        // Prefill login con el nuevo usuario
        _userController.text = usuario;
        _passController.text = clave;
        if (!mounted) return; // Evitar usar context si el widget fue desmontado
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      } else {
        // Intentar extraer mensaje de error
        String msg = 'No se pudo crear el usuario';
        try {
          final err = jsonDecode(resp.body);
          msg = err['detail']?.toString() ?? msg;
        } catch (_) {}
        _showMessage(msg);
      }
    } catch (e) {
      final isTimeout = e.toString().contains('TimeoutException');
      _showMessage(isTimeout ? 'Tiempo de espera agotado' : 'Error de conexión');
      debugPrint('Register error: $e');
    }
  }

  // Solicitar permisos de ubicación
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

  // Verificar si el GPS está habilitado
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

  // Obtener ubicación GPS
  Future<void> _getCurrentLocation() async {
    if (!_locationPermissionGranted) {
      await _requestPermissions();
      return;
    }

    if (!await _checkGPSEnabled()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = "Obteniendo ubicación GPS...";
    });

    try {
      // Use LocationSettings and wrap with timeout to replicate timeLimit
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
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
        _statusMessage = "Error al obtener ubicación: ${e.toString()}";
        _isLoading = false;
      });
    }
  }

  // Seleccionar imagen desde cámara o galería
  Future<void> _pickImage(ImageSource source) async {
  // Solicitar permisos según origen
  final ok = await _ensureImagePermission(source);
  if (!ok) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source);
      if (picked == null) return;

      // Comprimir la imagen al 50% de calidad
      final compressed = await FlutterImageCompress.compressWithFile(
        picked.path,
        quality: 50, // reducir a la mitad la calidad
      );

      if (compressed != null) {
        setState(() {
          _selectedImageBytes = Uint8List.fromList(compressed);
        });
      }
    } catch (e) {
      _showMessage('Error al seleccionar imagen: ${e.toString()}');
    }
  }

  // Solicitar permisos necesarios antes de abrir cámara/galería
  Future<bool> _ensureImagePermission(ImageSource source) async {
    try {
      if (source == ImageSource.camera) {
        final status = await Permission.camera.request();
        return status.isGranted;
      } else {
        // galería: solicitar photos (iOS) o storage (Android)
        if (mounted && Theme.of(context).platform == TargetPlatform.iOS) {
          final status = await Permission.photos.request();
          return status.isGranted;
        } else {
          // Android: manejar READ_MEDIA_IMAGES (Android 13+) o storage
          final status = await Permission.photos.request();
          if (status.isGranted) return true;
          final storage = await Permission.storage.request();
          return storage.isGranted;
        }
      }
    } catch (e) {
      _showMessage('Error al solicitar permisos: ${e.toString()}');
      return false;
    }
  }

  // Enviar datos al servidor
  Future<void> _sendDataToServer() async {
    if (_currentPosition == null) {
      _showMessage("Primero obtén la ubicación GPS");
      return;
    }

    // Validar que se haya seleccionado una imagen
    if (_selectedImageBytes == null) {
      _showMessage("Debes seleccionar una foto para el reporte");
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = "Enviando datos al servidor...";
    });

    try {
      // Obtener timestamp actual del dispositivo (hora local de Bogotá)
      // El servidor interpretará esto como hora de Bogotá directamente
      final now = DateTime.now();
      
      // Formatear timestamp sin microsegundos (ISO 8601 sin timezone)
      // Formato: YYYY-MM-DDTHH:mm:ss
      final timestamp = '${now.year.toString().padLeft(4, '0')}-'
          '${now.month.toString().padLeft(2, '0')}-'
          '${now.day.toString().padLeft(2, '0')}T'
          '${now.hour.toString().padLeft(2, '0')}:'
          '${now.minute.toString().padLeft(2, '0')}:'
          '${now.second.toString().padLeft(2, '0')}';
      
      debugPrint('🕐 Timestamp generado: $timestamp');
      
      // Codificar imagen a base64 (ya validamos que existe)
      final fotoBase64 = base64Encode(_selectedImageBytes!);

      final descripcion = _descripcionController.text.trim().isEmpty
        ? "Reporte enviado desde app móvil"
        : _descripcionController.text.trim();
      
      final data = {
        "latitud": _currentPosition!.latitude,
        "longitud": _currentPosition!.longitude,
        "timestamp": timestamp,
        "foto_base64": fotoBase64,
        "descripcion": descripcion,
        "tipo_reporte": _tipoReporte
      };

      // Agregar fechas de evento si es un evento cultural o deportivo
      debugPrint('📋 Tipo de reporte: $_tipoReporte');
      debugPrint('   Fecha inicio evento: $_fechaInicioEvento');
      debugPrint('   Fecha fin evento: $_fechaFinEvento');
      
      if (_tipoReporte == 'Eventos Culturales' || _tipoReporte == 'Eventos Deportivos') {
        debugPrint('✓ Es un evento cultural/deportivo');
        
        if (_fechaInicioEvento != null) {
          // Usar la fecha/hora local directamente (ya está en hora de Bogotá)
          final inicio = _fechaInicioEvento!;
          final fechaInicioStr = '${inicio.year.toString().padLeft(4, '0')}-'
              '${inicio.month.toString().padLeft(2, '0')}-'
              '${inicio.day.toString().padLeft(2, '0')}T'
              '${inicio.hour.toString().padLeft(2, '0')}:'
              '${inicio.minute.toString().padLeft(2, '0')}:'
              '${inicio.second.toString().padLeft(2, '0')}';
          data['fecha_inicio_evento'] = fechaInicioStr;
          debugPrint('  ✅ Agregando fecha_inicio_evento: $fechaInicioStr');
        } else {
          debugPrint('  ⚠️  fecha_inicio_evento es null');
        }
        
        if (_fechaFinEvento != null) {
          // Usar la fecha/hora local directamente (ya está en hora de Bogotá)
          final fin = _fechaFinEvento!;
          final fechaFinStr = '${fin.year.toString().padLeft(4, '0')}-'
              '${fin.month.toString().padLeft(2, '0')}-'
              '${fin.day.toString().padLeft(2, '0')}T'
              '${fin.hour.toString().padLeft(2, '0')}:'
              '${fin.minute.toString().padLeft(2, '0')}:'
              '${fin.second.toString().padLeft(2, '0')}';
          data['fecha_fin_evento'] = fechaFinStr;
          debugPrint('  ✅ Agregando fecha_fin_evento: $fechaFinStr');
        } else {
          debugPrint('  ⚠️  fecha_fin_evento es null');
        }
      } else {
        debugPrint('✗ No es un evento cultural/deportivo, no se agregan fechas');
      }
      
      debugPrint('📤 Datos a enviar: ${jsonEncode(data)}');

      final response = await http.post(
        Uri.parse(kApiUrl),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(data),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Tiempo de espera agotado. Verifica tu conexión a internet.');
        },
      );

      debugPrint('📥 Respuesta del servidor: ${response.statusCode}');
      
      if (response.statusCode == 200) {
        debugPrint('✅ Reporte enviado exitosamente');
        setState(() {
          _statusMessage = "¡Datos enviados exitosamente!";
          _isLoading = false;
          // Limpiar campos después de enviar exitosamente
          _selectedImageBytes = null;
          _descripcionController.clear();
          _fechaInicioEvento = null;
          _fechaFinEvento = null;
        });
        _showMessage("Reporte enviado correctamente", isSuccess: true);
      } else {
        // Intentar extraer mensaje de error del servidor
        String errorMsg = "Error del servidor (${response.statusCode})";
        try {
          final errorData = jsonDecode(response.body);
          if (errorData['detail'] != null) {
            errorMsg = errorData['detail'];
          }
        } catch (_) {
          // Si no se puede parsear, usar mensaje genérico
        }
        debugPrint('❌ Error del servidor: $errorMsg');
        throw Exception(errorMsg);
      }
    } catch (e) {
      debugPrint('❌ Error en envío de datos: $e');
      
      String errorMessage = "Error al enviar datos";
      
      if (e.toString().contains('SocketException') || e.toString().contains('NetworkException')) {
        errorMessage = "Sin conexión a internet";
      } else if (e.toString().contains('TimeoutException') || e.toString().contains('agotado')) {
        errorMessage = "Tiempo de espera agotado";
      } else if (e.toString().contains('FormatException')) {
        errorMessage = "Error en formato de datos";
      } else if (e.toString().contains('Exception: ')) {
        // Extraer mensaje después de "Exception: "
        final parts = e.toString().split('Exception: ');
        if (parts.length > 1) {
          errorMessage = parts[1];
        }
      }
      
      setState(() {
        _statusMessage = errorMessage;
        _isLoading = false;
      });
      _showMessage(errorMessage);
    }
  }

  // Mostrar mensaje emergente por encima del Drawer usando Overlay
  void _showMessage(String message, {bool isSuccess = false}) {
    if (!mounted) return;

    // Si hay un mensaje visible, eliminarlo antes de mostrar el nuevo
    _overlayEntry?.remove();
    _overlayEntry = null;

  final overlay = Overlay.of(context, rootOverlay: true);

    _overlayEntry = OverlayEntry(
      builder: (context) {
        return Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: SafeArea(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: (isSuccess ? Colors.green : Colors.red).withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    )
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSuccess ? Icons.check_circle : Icons.error,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(color: Colors.white, fontSize: 15),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_overlayEntry!);

    // Retirar automáticamente después de 3 segundos
    Future.delayed(const Duration(seconds: 3)).then((_) {
      if (mounted) {
        _overlayEntry?.remove();
        _overlayEntry = null;
      }
    });
  }

  Future<void> _getLocationAndSendData() async {
  // Seguridad adicional: no permitir enviar si no hay sesión activa
  if (!_isLoggedIn) {
    _showMessage("Debes iniciar sesión para enviar el reporte");
    return;
  }
  await _getCurrentLocation(); // obtiene ubicación

  if (_currentPosition != null) {
    await _sendDataToServer(); // si se obtuvo, envía al servidor
  } else {
    _showMessage("No se pudo obtener la ubicación");
  }
}



  // Validar formato de correo electrónico
  bool _isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
    );
    return emailRegex.hasMatch(email);
  }

  // Formatear coordenadas para mostrar
  String _formatCoordinate(double coordinate) {
    return coordinate.toStringAsFixed(6);
  }

  // Abrir URL del mapa en navegador - método separado para evitar use_build_context_synchronously
  void _openMapUrl() {
    final primary = Uri.parse('http://reportapp.ddns.net/mapa');
    final alt = Uri.parse('https://reportapp.ddns.net/mapa');
    
    launchUrl(primary, mode: LaunchMode.platformDefault).then((success) {
      if (!success) {
        // Intentar con https si http falla
        launchUrl(alt, mode: LaunchMode.platformDefault).then((altSuccess) {
          if (!altSuccess && mounted) {
            _showMessage('No se pudo abrir el navegador para el mapa');
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ReportApp'),
        centerTitle: true,
        backgroundColor: Colors.red.shade600,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      drawer: Drawer(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          children: [
            if (!_isLoggedIn) ...[
              // Interfaz de login
              const Text(
                'Iniciar Sesión',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _userController,
                decoration: const InputDecoration(
                  labelText: 'Usuario',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person, color: Colors.black),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Contraseña',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock, color: Colors.black),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _isLoggingIn ? null : _performLogin,
                icon: _isLoggingIn 
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.login),
                label: Text(_isLoggingIn ? 'Autenticando...' : 'Entrar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.black,
                  iconColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _openRegisterDialog,
                icon: const Icon(Icons.person_add),
                label: const Text('Crear usuario'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.black,
                  iconColor: Colors.black
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  _openRecoverUserDialog();
                },
                child: const Text(
                  'Recuperar Usuario',
                  style: TextStyle(
                    color: Colors.blue,
                    decoration: TextDecoration.underline,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ] else ...[
              // Interfaz cuando está logueado
              const Icon(
                Icons.account_circle,
                size: 64,
                color: Colors.green,
              ),
              const SizedBox(height: 16),
              Text(
                '¡Hola $_loggedInUser!',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Sesión activa',
                style: TextStyle(
                  color: Colors.green,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop(); // Cerrar drawer
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => UserProfileScreen(
                        userEmail: _loggedInUserEmail,
                        userName: _loggedInUser,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.person),
                label: const Text('Mi Perfil'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  iconColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _performLogout,
                icon: const Icon(Icons.logout),
                label: const Text('Cerrar Sesión'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  iconColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ],
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Tarjeta de estado
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    // Indicador visual de estado
                    _getStatusIconAndColor()['isLoading']
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                _getStatusIconAndColor()['color'],
                              ),
                            ),
                          )
                        : Icon(
                            _getStatusIconAndColor()['icon'],
                            size: 20,
                            color: _getStatusIconAndColor()['color'],
                          ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _statusMessage,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.normal,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Información de ubicación
            if (_currentPosition != null) ...[
              Card(
                elevation: 1,
                color: Colors.grey.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            height: 42,
                            width: 42,
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.location_on_outlined,
                                color: Colors.red.shade600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ubicación actual',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black.withValues(alpha: 0.85),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Coordenadas capturadas desde tu dispositivo',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _buildLocationDataItem(
                              'Latitud',
                              _formatCoordinate(_currentPosition!.latitude),
                              Icons.explore,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildLocationDataItem(
                              'Longitud',
                              _formatCoordinate(_currentPosition!.longitude),
                              Icons.explore_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildLocationDataItem(
                              'Precisión',
                              '${_currentPosition!.accuracy.toStringAsFixed(1)} m',
                              Icons.gps_fixed,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildLocationDataItem(
                              'Hora',
                              DateFormat('HH:mm:ss').format(
                                DateTime.fromMillisecondsSinceEpoch(
                                  _currentPosition!.timestamp.millisecondsSinceEpoch,
                                ),
                              ),
                              Icons.access_time,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            
            // Botones
            if (!_locationPermissionGranted)
              ElevatedButton.icon(
                onPressed: _requestPermissions,
                icon: const Icon(Icons.security),
                label: const Text('Solicitar Permisos'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            
            const SizedBox(height: 16),
            
            // Selector de tipo de reporte
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tipo de Reporte:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _tipoReporte,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Daños en Planta Urbanisticas',
                          child: Text('Daños en Planta Urbanísticas'),
                        ),
                        DropdownMenuItem(
                          value: 'Eventos Culturales',
                          child: Text('Eventos Culturales'),
                        ),
                        DropdownMenuItem(
                          value: 'Eventos Deportivos',
                          child: Text('Eventos Deportivos'),
                        ),
                        DropdownMenuItem(
                          value: 'Obras en Proceso',
                          child: Text('Obras en Proceso'),
                        ),
                      ],
                      onChanged: (String? newValue) {
                        setState(() {
                          _tipoReporte = newValue!;
                          // Resetear fechas si no es evento
                          if (_tipoReporte != 'Eventos Culturales' && _tipoReporte != 'Eventos Deportivos') {
                            _fechaInicioEvento = null;
                            _fechaFinEvento = null;
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 10),
            // Image selector and preview
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Foto (opcional):', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt, color: Colors.black,),
                          label: const Text('Cámara'),
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.black,
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.photo_library, color: Colors.black,),
                        
                          label: const Text('Galería'),
                          style: ElevatedButton.styleFrom(
                            foregroundColor: Colors.black,
                          ),
                        ),

                        if (_selectedImageBytes != null) ...[
                          const SizedBox(height: 12),
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: SizedBox(
                              width: 250,
                              height: 192,
                              child: Image.memory(
                                      _selectedImageBytes!,
                                      fit: BoxFit.cover,
                                    )
                              ),
                            )                           
                          ),
                        ]
                      ],
                    ),
                    
                    // Selectores de fecha para eventos
                    if (_tipoReporte == 'Eventos Culturales' || _tipoReporte == 'Eventos Deportivos') ...[
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 8),
                      const Text(
                        'Fechas del Evento:',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 12),
                      
                      // Selector de fecha/hora de inicio
                      InkWell(
                        onTap: () async {
                          final DateTime? pickedDate = await showDatePicker(
                            context: context,
                            initialDate: _fechaInicioEvento ?? DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          
                          if (pickedDate != null) {
                            if (!mounted) return;
                            final TimeOfDay? pickedTime = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.fromDateTime(_fechaInicioEvento ?? DateTime.now()),
                              initialEntryMode: TimePickerEntryMode.dial,
                              builder: (pickerContext, child) {
                                final mediaQueryData = MediaQuery.of(pickerContext);
                                return MediaQuery(
                                  data: mediaQueryData.copyWith(alwaysUse24HourFormat: false),
                                  child: child ?? const SizedBox.shrink(),
                                );
                              },
                            );
                            
                            if (pickedTime != null) {
                              final DateTime nuevoInicio = DateTime(
                                pickedDate.year,
                                pickedDate.month,
                                pickedDate.day,
                                pickedTime.hour,
                                pickedTime.minute,
                              );
                              bool reinicioFin = false;
                              setState(() {
                                _fechaInicioEvento = nuevoInicio;
                                if (_fechaFinEvento != null && _fechaFinEvento!.isBefore(nuevoInicio)) {
                                  _fechaFinEvento = null;
                                  reinicioFin = true;
                                }
                              });
                              if (reinicioFin) {
                                _showMessage('La fecha de fin se reinició porque era anterior al inicio');
                              }
                            }
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.event, color: Colors.red),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Inicio del Evento',
                                      style: TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                    Text(
                                      _fechaInicioEvento != null
                                          ? DateFormat('dd/MM/yyyy - hh:mm a', 'es_CO').format(_fechaInicioEvento!)
                                          : 'Seleccionar fecha y hora',
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 12),
                      
                      // Selector de fecha/hora de fin
                      InkWell(
                        onTap: () async {
                          if (_fechaInicioEvento == null) {
                            _showMessage('Primero define la fecha y hora de inicio del evento');
                            return;
                          }

                          final DateTime fechaInicio = _fechaInicioEvento!;
                          final DateTime initialBase = _fechaFinEvento ?? fechaInicio;
                          final DateTime? pickedDate = await showDatePicker(
                            context: context,
                            initialDate: initialBase.isBefore(fechaInicio) ? fechaInicio : initialBase,
                            firstDate: fechaInicio,
                            lastDate: fechaInicio.add(const Duration(days: 365)),
                          );
                          
                          if (pickedDate != null) {
                            if (!mounted) return;
                            final TimeOfDay? pickedTime = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.fromDateTime(initialBase),
                              initialEntryMode: TimePickerEntryMode.dial,
                              builder: (pickerContext, child) {
                                final mediaQueryData = MediaQuery.of(pickerContext);
                                return MediaQuery(
                                  data: mediaQueryData.copyWith(alwaysUse24HourFormat: false),
                                  child: child ?? const SizedBox.shrink(),
                                );
                              },
                            );
                            
                            if (pickedTime != null) {
                              final DateTime fechaFinSeleccionada = DateTime(
                                pickedDate.year,
                                pickedDate.month,
                                pickedDate.day,
                                pickedTime.hour,
                                pickedTime.minute,
                              );

                              if (fechaFinSeleccionada.isBefore(fechaInicio)) {
                                _showMessage('La fecha y hora de fin no pueden ser anteriores al inicio');
                                return;
                              }

                              setState(() {
                                _fechaFinEvento = fechaFinSeleccionada;
                              });
                            }
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.event_available, color: Colors.red),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Fin del Evento',
                                      style: TextStyle(fontSize: 12, color: Colors.grey),
                                    ),
                                    Text(
                                      _fechaFinEvento != null
                                          ? DateFormat('dd/MM/yyyy - hh:mm a', 'es_CO').format(_fechaFinEvento!)
                                          : 'Seleccionar fecha y hora',
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: _descripcionController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Descripción (opcional)',
                        hintText: 'Escribe detalles del reporte...',
                        border: OutlineInputBorder(),
                      ),
                    ),

                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            ElevatedButton.icon(
              onPressed: (_isLoading || !_isLoggedIn || (_userStatusGlobal != null && _userStatusGlobal!.verificado == false)) ? null : _getLocationAndSendData,
              icon: _isLoading 
                ? const SizedBox(
                    width: 20, 
                    height: 20, 
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.send),
              label: Text(_isLoading ? 'Procesando...' : 'Enviar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            if (!_isLoggedIn) ...[
              const SizedBox(height: 8),
              const Text(
                'Debes iniciar sesión para habilitar el botón de envío.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54),
              ),
            ] else if (_userStatusGlobal != null && !_userStatusGlobal!.verificado) ...[
              const SizedBox(height: 8),
              const Text(
                'Debes verificar tu cuenta para habilitar el envío de reportes.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.orange),
              ),
            ],
            
            const SizedBox(height: 16),
            
            // Botón para ver mapa en tiempo real
            ElevatedButton.icon(
              onPressed: _openMapUrl,
              icon: const Icon(Icons.map_rounded),
              label: const Text('Ver Mapa en Tiempo Real'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Información adicional
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            Icons.info_rounded,
                            size: 20,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Información',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    
                    // Lista de información
                    _buildInfoItem(
                      Icons.cloud_upload_rounded,
                      'Los datos se envían al servidor remoto de ReportApp',
                    ),
                    const SizedBox(height: 6),
                    _buildInfoItem(
                      Icons.gps_fixed_rounded,
                      'Al enviar se obtiene la ubicación de su dispositivo móvil',
                    ),
                    const SizedBox(height: 6),
                    _buildInfoItem(
                      Icons.api_rounded,
                      'API: http://reportapp.ddns.net/api/reportes/',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ======================= Recuperación de Usuario =======================
  Future<void> _openRecoverUserDialog() async {
    final emailController = TextEditingController();
    final codeController = TextEditingController();
    final newPasswordController = TextEditingController();
    bool codeSent = false;
    bool sending = false;
    bool verifying = false;

    await showDialog(
      context: context,
      barrierDismissible: !sending && !verifying,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            Future<void> sendCode() async {
              final email = emailController.text.trim();
              if (!_isValidEmail(email)) {
                _showMessage('Email inválido');
                return;
              }
              setLocal(() { sending = true; });
              try {
                final resp = await http.post(
                  Uri.parse('${kApiUrl.replaceAll('/reportes/', '')}/recuperar-usuario/enviar-codigo'),
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode({'email': email}),
                ).timeout(const Duration(seconds: 15));
                if (resp.statusCode == 200) {
                  final data = jsonDecode(resp.body);
                  if (data['success'] == true) {
                    setLocal(() { codeSent = true; });
                    _showMessage('Código enviado. Revisa tu correo', isSuccess: true);
                  } else {
                    _showMessage(data['message'] ?? 'Error enviando código');
                  }
                } else {
                  final err = jsonDecode(resp.body);
                  _showMessage(err['detail'] ?? 'Error enviando código');
                }
              } catch (e) {
                _showMessage('Error de conexión');
              } finally {
                setLocal(() { sending = false; });
              }
            }

            Future<void> verifyCode() async {
              final email = emailController.text.trim();
              final codigo = codeController.text.trim();
              final nuevaClave = newPasswordController.text.trim();
              if (nuevaClave.length < 6) {
                _showMessage('La nueva contraseña debe tener al menos 6 caracteres');
                return;
              }
              if (codigo.length != 6 || !RegExp(r'^\d{6}$').hasMatch(codigo)) { // simple safeguard
                _showMessage('Código inválido');
                return;
              }
              setLocal(() { verifying = true; });
              try {
                final resp = await http.post(
                  Uri.parse('${kApiUrl.replaceAll('/reportes/', '')}/recuperar-usuario/verificar'),
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode({'email': email, 'codigo': codigo, 'nueva_clave': nuevaClave}),
                ).timeout(const Duration(seconds: 15));
                // Verificar que el contexto del diálogo siga activo
                if (!ctx.mounted) return;
                if (resp.statusCode == 200) {
                  final data = jsonDecode(resp.body);
                  if (data['success'] == true && data['usuario'] != null) {
                    if (Navigator.of(ctx).canPop()) {
                      Navigator.of(ctx).pop();
                    }
                    // Asegurar que el State principal siga montado antes de usar setState / overlay
                    if (!mounted) return;
                    setState(() { _userController.text = data['usuario']; });
                    _showMessage('Contraseña actualizada. Usuario: ${data['usuario']}', isSuccess: true);
                  } else {
                    _showMessage(data['message'] ?? 'No se pudo recuperar');
                  }
                } else {
                  final err = jsonDecode(resp.body);
                  _showMessage(err['detail'] ?? 'Error verificando código');
                }
              } catch (e) {
                _showMessage('Error de conexión');
              } finally {
                setLocal(() { verifying = false; });
              }
            }

            return AlertDialog(
              title: const Text('Recuperar Usuario'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: emailController,
                      enabled: !codeSent && !sending && !verifying,
                      decoration: const InputDecoration(
                        labelText: 'Correo registrado',
                        prefixIcon: Icon(Icons.email, color: Colors.black),
                      ),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPasswordController,
                      enabled: !verifying,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Nueva contraseña',
                        prefixIcon: Icon(Icons.lock_outline, color: Colors.black),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (codeSent) ...[
                      TextField(
                        controller: codeController,
                        maxLength: 6,
                        decoration: const InputDecoration(
                          labelText: 'Código de 6 dígitos',
                          prefixIcon: Icon(Icons.verified_user, color: Colors.black),
                          counterText: '',
                        ),
                        keyboardType: TextInputType.number,
                      ),
                    ],
                    const SizedBox(height: 8),
                    if (!codeSent)
                      const Text(
                        'Te enviaremos un código temporal para revelar tu nombre de usuario.',
                        style: TextStyle(color: Colors.grey, fontSize: 13),
                      )
                    else
                      const Text('Ingresa el código recibido para mostrar tu usuario.'),
                  ],
                ),
              ),
              actions: [
                if (!codeSent) ElevatedButton(
                  onPressed: sending ? null : sendCode,
                  child: sending
                      ? const SizedBox(height:16,width:16,child:CircularProgressIndicator(strokeWidth:2))
                      : const Text('Enviar Código'),
                ) else ElevatedButton(
                  onPressed: verifying ? null : verifyCode,
                  child: verifying
                      ? const SizedBox(height:16,width:16,child:CircularProgressIndicator(strokeWidth:2))
                      : const Text('Verificar'),
                ),
                TextButton(
                  onPressed: (sending || verifying) ? null : () => Navigator.of(ctx).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('Cerrar'),
                ),
              ],
            );
          },
        );
      }
    );
  }
}

// Pantalla de perfil de usuario
class UserProfileScreen extends StatefulWidget {
  final String userEmail;
  final String userName;

  const UserProfileScreen({
    super.key,
    required this.userEmail,
    required this.userName,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> with WidgetsBindingObserver {
  UserStatus? _userStatus;
  bool _isLoading = true;
  bool _isSendingCode = false;
  bool _isVerifyingCode = false;
  final TextEditingController _codeController = TextEditingController();
  int _resumeTick = 0; // contador para forzar rebuild tras resume

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Al volver (resumed) forzamos un pequeño repaint para evitar corrupción de texto
    if (state == AppLifecycleState.resumed && mounted) {
      // Programamos tras el frame para asegurar que el motor esté estable
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _resumeTick++; // cambia key y fuerza reconstrucción profunda
          });
        }
      });
    }
  }

  // Cargar estado del usuario
  Future<void> _loadUserStatus() async {
    setState(() => _isLoading = true);
    
    try {
      final response = await http.get(
        Uri.parse('${kApiUrl.replaceAll('/reportes/', '')}/usuario-estado/${widget.userEmail}'),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _userStatus = UserStatus.fromJson(data);
          _isLoading = false;
        });
      } else {
        throw Exception('Error al cargar estado del usuario');
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showErrorSnackBar('Error al cargar estado del usuario: $e');
    }
  }

  // Enviar código de verificación
  Future<void> _sendVerificationCode() async {
    setState(() => _isSendingCode = true);
    
    try {
      final payload = {'email': widget.userEmail};
      
      final response = await http.post(
        Uri.parse('${kApiUrl.replaceAll('/reportes/', '')}/enviar-codigo'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        _showSuccessSnackBar('Código enviado a tu email. Expira en 15 minutos.');
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['detail'] ?? 'Error enviando código');
      }
    } catch (e) {
      _showErrorSnackBar('Error enviando código: $e');
    } finally {
      setState(() => _isSendingCode = false);
    }
  }

  // Verificar código
  Future<void> _verifyCode() async {
    final codigo = _codeController.text.trim();
    
    if (codigo.length != 6 || !RegExp(r'^\d{6}$').hasMatch(codigo)) {
      _showErrorSnackBar('Ingresa un código válido de 6 dígitos');
      return;
    }

    setState(() => _isVerifyingCode = true);
    
    try {
      final payload = {'codigo': codigo};
      
      final response = await http.post(
        Uri.parse('${kApiUrl.replaceAll('/reportes/', '')}/verificar-codigo'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        _showSuccessSnackBar('¡Cuenta verificada exitosamente!');
        _codeController.clear();
        await _loadUserStatus(); // Recargar estado
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['detail'] ?? 'Error verificando código');
      }
    } catch (e) {
      _showErrorSnackBar('Error verificando código: $e');
    } finally {
      setState(() => _isVerifyingCode = false);
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil de Usuario'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              key: ValueKey('profile_scroll_$_resumeTick'),
              padding: const EdgeInsets.all(16),
              child: Column(
                key: ValueKey('profile_column_$_resumeTick'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Información del usuario
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Información Personal',
                            style: TextStyle(
                              fontSize: 18,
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
                          const Text(
                            'Estado de Verificación',
                            style: TextStyle(
                              fontSize: 18,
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
                                    ? Colors.green
                                    : Colors.orange,
                                size: 24,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _userStatus?.estadoTexto ?? 'Cargando...',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: _userStatus?.verificado == true
                                        ? Colors.green
                                        : Colors.orange,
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
                            const Text(
                              'Verificar Cuenta',
                              style: TextStyle(
                                fontSize: 18,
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
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.email),
                                label: Text(_isSendingCode
                                    ? 'Enviando código...'
                                    : 'Enviar código de verificación'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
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
                                hintText: 'Ingresa el código de 6 dígitos',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.security, color: Colors.black),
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
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.check_circle),
                                label: Text(_isVerifyingCode
                                    ? 'Verificando...'
                                    : 'Verificar código'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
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
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 16),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _codeController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}