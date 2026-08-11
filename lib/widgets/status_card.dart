import 'package:flutter/material.dart';

/// Tarjeta de estado que muestra el estado actual de la aplicación
/// Usa el sistema de diseño shadcn_flutter
class StatusCard extends StatelessWidget {
  final String message;
  final bool isLoading;
  final StatusType type;

  const StatusCard({
    super.key,
    required this.message,
    this.isLoading = false,
    this.type = StatusType.info,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _buildIcon(theme),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIcon(ThemeData theme) {
    if (isLoading) {
      return SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(_getColor()),
        ),
      );
    }
    
    return Icon(
      _getIcon(),
      size: 20,
      color: _getColor(),
    );
  }

  IconData _getIcon() {
    switch (type) {
      case StatusType.success:
        return Icons.check_circle_rounded;
      case StatusType.error:
        return Icons.error_rounded;
      case StatusType.loading:
        return Icons.sync_rounded;
      case StatusType.location:
        return Icons.location_on_rounded;
      case StatusType.permission:
        return Icons.shield_rounded;
      case StatusType.gpsOff:
        return Icons.gps_off_rounded;
      case StatusType.info:
        return Icons.info_rounded;
    }
  }

  Color _getColor() {
    switch (type) {
      case StatusType.success:
        return const Color(0xFF16A34A); // green-600
      case StatusType.error:
        return const Color(0xFFDC2626); // red-600
      case StatusType.loading:
        return const Color(0xFF2563EB); // blue-600
      case StatusType.location:
        return const Color(0xFFEA580C); // orange-600
      case StatusType.permission:
        return const Color(0xFFD97706); // amber-600
      case StatusType.gpsOff:
        return const Color(0xFFDC2626); // red-600
      case StatusType.info:
        return const Color(0xFF9333EA); // purple-600
    }
  }

  /// Factory para determinar el tipo de estado basado en el mensaje
  static StatusCard fromMessage(String message, {bool isLoading = false}) {
    StatusType type = StatusType.info;
    
    if (message.contains("exitosamente") || message.contains("Ubicación obtenida")) {
      type = StatusType.success;
    } else if (message.contains("Error") || message.contains("denegados") || message.contains("deshabilitado")) {
      type = StatusType.error;
    } else if (message.contains("Enviando") || message.contains("Obteniendo")) {
      type = StatusType.loading;
    } else if (message.contains("Permisos concedidos") || message.contains("Obtener Ubicación")) {
      type = StatusType.location;
    } else if (message.contains("permisos") || message.contains("necesitan")) {
      type = StatusType.permission;
    } else if (message.contains("GPS") && message.contains("deshabilitado")) {
      type = StatusType.gpsOff;
    }
    
    return StatusCard(
      message: message,
      isLoading: isLoading,
      type: type,
    );
  }
}

enum StatusType {
  success,
  error,
  loading,
  location,
  permission,
  gpsOff,
  info,
}
