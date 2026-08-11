import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

/// Tipos de reporte disponibles
const List<String> kTiposReporte = [
  'Daños en Planta Urbanisticas',
  'Eventos Culturales',
  'Eventos Deportivos',
  'Obras en Proceso',
];

/// Tipos de obra para reportes de "Obras en Proceso"
const List<String> kTiposObra = [
  'Centros Administrativos y de Servicios',
  'Centros de Interés Cultural',
  'Espacios de Uso Comunitario',
  'Espacios Destinados a Deportes',
  'Infraestructura de Acueducto y Alcantarillado',
  'Infraestructura de Energía',
  'Infraestructura de Gas',
  'Infraestructura de Irrigación',
  'Infraestructura de Salud',
  'Infraestructura de Telecomunicaciones',
  'Infraestructura Educativa',
  'Infraestructura Vial y Transporte',
  'Muelles y Espacios Portuarios',
  'Obras de Mitigación de Riesgos',
  'Obras de Saneamiento Básico',
  'Otras Obras de Infraestructura Social',
  'Parques y Espacios Públicos',
  'Puentes y Pasarelas',
];

/// Widget de formulario de reporte que integra todos los campos
/// Usa el sistema de diseño shadcn_flutter
class ReportForm extends StatefulWidget {
  final String tipoReporte;
  final Uint8List? selectedImageBytes;
  final DateTime? fechaInicioEvento;
  final DateTime? fechaFinEvento;
  final TextEditingController descripcionController;
  final ValueChanged<String> onTipoReporteChanged;
  final VoidCallback onPickImageCamera;
  final VoidCallback onPickImageGallery;
  final VoidCallback? onFechaInicioTap;
  final VoidCallback? onFechaFinTap;

  const ReportForm({
    super.key,
    required this.tipoReporte,
    required this.selectedImageBytes,
    required this.fechaInicioEvento,
    required this.fechaFinEvento,
    required this.descripcionController,
    required this.onTipoReporteChanged,
    required this.onPickImageCamera,
    required this.onPickImageGallery,
    this.onFechaInicioTap,
    this.onFechaFinTap,
  });

  @override
  State<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportForm> {
  String? _tipoObra;

  bool get _isEvento =>
      widget.tipoReporte == 'Eventos Culturales' ||
      widget.tipoReporte == 'Eventos Deportivos';

  bool get _isObra => widget.tipoReporte == 'Obras en Proceso';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selector de tipo de reporte
            _buildTipoReporteSelector(theme),

            // Selector de tipo de obra (solo para "Obras en Proceso")
            if (_isObra) ...[
              const SizedBox(height: 16),
              _buildTipoObraSelector(theme),
            ],

            const SizedBox(height: 16),

            // Selector de imagen
            _buildImageSelector(theme),
            
            // Selector de fechas para eventos
            if (_isEvento) ...[
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Fechas del Evento:',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _buildDateSelector(
                context,
                theme,
                label: 'Inicio del Evento',
                icon: Icons.event,
                fecha: widget.fechaInicioEvento,
                onTap: widget.onFechaInicioTap,
              ),
              const SizedBox(height: 12),
              _buildDateSelector(
                context,
                theme,
                label: 'Fin del Evento',
                icon: Icons.event_available,
                fecha: widget.fechaFinEvento,
                onTap: widget.onFechaFinTap,
              ),
            ],
            
            const SizedBox(height: 16),
            
            // Campo de descripción
            TextField(
              controller: widget.descripcionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipoReporteSelector(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tipo de Reporte:',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: widget.tipoReporte,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          hint: const Text('Selecciona un tipo'),
          isExpanded: true,
          items: kTiposReporte.map((tipo) {
            return DropdownMenuItem<String>(
              value: tipo,
              child: Text(tipo),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _tipoObra = null);
              widget.onTipoReporteChanged(value);
            }
          },
        ),
      ],
    );
  }

  Widget _buildTipoObraSelector(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tipo de Obra:',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: _tipoObra,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          hint: const Text('Selecciona el tipo de obra'),
          isExpanded: true,
          items: kTiposObra.map((tipo) {
            return DropdownMenuItem<String>(
              value: tipo,
              child: Text(tipo, style: const TextStyle(fontSize: 14)),
            );
          }).toList(),
          onChanged: (value) {
            setState(() => _tipoObra = value);
          },
        ),
      ],
    );
  }

  Widget _buildImageSelector(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Foto (opcional):',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: widget.onPickImageCamera,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Cámara'),
            ),
            OutlinedButton.icon(
              onPressed: widget.onPickImageGallery,
              icon: const Icon(Icons.photo_library),
              label: const Text('Galería'),
            ),
          ],
        ),
        if (widget.selectedImageBytes != null) ...[
          const SizedBox(height: 12),
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                width: 250,
                height: 192,
                child: Image.memory(
                  widget.selectedImageBytes!,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDateSelector(
    BuildContext context,
    ThemeData theme, {
    required String label,
    required IconData icon,
    required DateTime? fecha,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: theme.dividerColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    fecha != null
                        ? DateFormat('dd/MM/yyyy - hh:mm a', 'es_CO').format(fecha)
                        : 'Seleccionar fecha y hora',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
