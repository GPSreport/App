import 'package:flutter/material.dart';

/// Tarjeta de información adicional de la aplicación
class InfoCard extends StatelessWidget {
  final String apiUrl;

  const InfoCard({
    super.key,
    required this.apiUrl,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.info_rounded,
                    size: 20,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Información',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _InfoItem(
              icon: Icons.cloud_upload_rounded,
              text: 'Los datos se envían al servidor remoto de ReportApp',
            ),
            const SizedBox(height: 8),
            _InfoItem(
              icon: Icons.gps_fixed_rounded,
              text: 'Al enviar se obtiene la ubicación de su dispositivo móvil',
            ),
            const SizedBox(height: 8),
            _InfoItem(
              icon: Icons.api_rounded,
              text: 'API: $apiUrl/reportes/',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoItem({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '• $text',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
