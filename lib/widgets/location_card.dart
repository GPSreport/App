import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

/// Tarjeta que muestra los datos de ubicación GPS
/// Usa el sistema de diseño shadcn_flutter
class LocationCard extends StatelessWidget {
  final Position position;

  const LocationCard({
    super.key,
    required this.position,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(theme),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _LocationDataItem(
                    label: 'Latitud',
                    value: _formatCoordinate(position.latitude),
                    icon: Icons.explore,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _LocationDataItem(
                    label: 'Longitud',
                    value: _formatCoordinate(position.longitude),
                    icon: Icons.explore_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _LocationDataItem(
                    label: 'Precisión',
                    value: '${position.accuracy.toStringAsFixed(1)} m',
                    icon: Icons.gps_fixed,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _LocationDataItem(
                    label: 'Hora',
                    value: DateFormat('HH:mm:ss').format(
                      DateTime.fromMillisecondsSinceEpoch(
                        position.timestamp.millisecondsSinceEpoch,
                      ),
                    ),
                    icon: Icons.access_time,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Icon(
              Icons.location_on_outlined,
              color: theme.colorScheme.onPrimaryContainer,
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
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Coordenadas capturadas desde tu dispositivo',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatCoordinate(double coordinate) {
    return coordinate.toStringAsFixed(6);
  }
}

class _LocationDataItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _LocationDataItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
        color: theme.colorScheme.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
