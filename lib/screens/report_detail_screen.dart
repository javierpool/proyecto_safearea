import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/report_service.dart';
import '../models/report_model.dart';
import 'edit_report_screen.dart';

class ReportDetailScreen extends StatelessWidget {
  final Report report;

  const ReportDetailScreen({super.key, required this.report});

  Color _getStatusColor(String status) {
    switch (status) {
      case 'activo':
        return Colors.orange;
      case 'en_proceso':
        return Colors.blue;
      case 'resuelto':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'robo':
        return 'Robo';
      case 'incendio':
        return 'Incendio';
      case 'emergencia':
        return 'Emergencia';
      case 'accidente':
        return 'Accidente';
      case 'otro':
        return 'Otro';
      default:
        return type;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _maskedLocation(String location) {
    final noDigits = location.replaceAll(RegExp(r'[0-9]'), '');
    final parts = noDigits.split(',');
    if (parts.length <= 1) return noDigits.trim();
    return parts.sublist(parts.length - 2).join(',').trim();
  }

  Widget _buildStatusButton(
    BuildContext context,
    String status,
    Report report,
    ReportService reportService,
  ) {
    return OutlinedButton(
      onPressed: report.status == status
          ? null
          : () async {
              final error = await reportService.changeReportStatus(report.id, status);
              if (error != null) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(error)),
                  );
                }
              }
            },
      style: OutlinedButton.styleFrom(
        side: BorderSide(
          color: report.status == status ? _getStatusColor(status) : Colors.grey,
        ),
        backgroundColor: report.status == status ? _getStatusColor(status).withOpacity(0.1) : null,
      ),
      child: Text(
        status.replaceAll('_', ' ').toUpperCase(),
        style: TextStyle(
          color: report.status == status ? _getStatusColor(status) : Colors.grey,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final reportService = Provider.of<ReportService>(context);
    final bool isOwner = authService.currentUser?.id == report.userId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalles del Reporte'),
        actions: [
          if (isOwner)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => EditReportScreen(report: report),
                  ),
                );
              },
            ),
          if (isOwner)
            IconButton(
              icon: const Icon(Icons.delete_forever),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Eliminar reporte'),
                    content: const Text('¿Deseas eliminar este reporte?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                      TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Eliminar')),
                    ],
                  ),
                );
                if (confirm == true) {
                  final err = await reportService.softDeleteReport(report.id);
                  if (context.mounted) {
                    if (err == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Reporte eliminado')),
                      );
                      Navigator.pop(context);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
                    }
                  }
                }
              },
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: ListView(
          children: [
            // Header con tipo y estado
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _getStatusColor(report.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _getStatusColor(report.status)),
                  ),
                  child: Text(
                    report.status.replaceAll('_', ' ').toUpperCase(),
                    style: TextStyle(
                      color: _getStatusColor(report.status),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _getTypeLabel(report.type).toUpperCase(),
                    style: const TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Título
            Text(
              report.title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // Fecha
            Text(
              'Reportado el ${_formatDate(report.createdAt)}',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),

            // Ubicación
            ListTile(
              leading: const Icon(Icons.location_on, color: Colors.red),
              title: const Text('Ubicación'),
              subtitle: Text(isOwner ? report.location : _maskedLocation(report.location)),
            ),
            const Divider(),

            // Descripción
            ListTile(
              leading: const Icon(Icons.description, color: Colors.blue),
              title: const Text('Descripción'),
              subtitle: Text(report.description),
            ),
            const Divider(),

            // Información adicional
            ListTile(
              leading: const Icon(Icons.info, color: Colors.green),
              title: const Text('ID del Reporte'),
              subtitle: Text(report.id),
            ),
            const Divider(),

            // Gestión de estados (RF-07)
            if (isOwner) ...[
              const SizedBox(height: 16),
              const Text(
                'Cambiar Estado:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  _buildStatusButton(context, 'activo', report, reportService),
                  _buildStatusButton(context, 'en_proceso', report, reportService),
                  _buildStatusButton(context, 'resuelto', report, reportService),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}