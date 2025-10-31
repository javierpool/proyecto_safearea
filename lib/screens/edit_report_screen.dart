import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/report_service.dart';
import '../models/report_model.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/loading_button.dart';

class EditReportScreen extends StatefulWidget {
  final Report report;

  const EditReportScreen({super.key, required this.report});

  @override
  State<EditReportScreen> createState() => _EditReportScreenState();
}

class _EditReportScreenState extends State<EditReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  String _selectedType = 'robo';
  final List<String> _reportTypes = ['robo', 'incendio', 'emergencia', 'accidente', 'otro'];

  @override
  void initState() {
    super.initState();
    _titleController.text = widget.report.title;
    _descriptionController.text = widget.report.description;
    _locationController.text = widget.report.location;
    _selectedType = widget.report.type;
  }

  void _updateReport() async {
    if (_formKey.currentState!.validate()) {
      final reportService = Provider.of<ReportService>(context, listen: false);

      final updatedReport = widget.report.copyWith(
        type: _selectedType,
        title: _titleController.text,
        description: _descriptionController.text,
        location: _locationController.text,
        updatedAt: DateTime.now(),
      );

      final error = await reportService.updateReport(updatedReport);

      if (!mounted) return;
      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reporte actualizado exitosamente')),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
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

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays > 0) {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year} a las ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (difference.inHours > 0) {
      return 'Hace ${difference.inHours} hora${difference.inHours > 1 ? 's' : ''}';
    } else if (difference.inMinutes > 0) {
      return 'Hace ${difference.inMinutes} minuto${difference.inMinutes > 1 ? 's' : ''}';
    } else {
      return 'Hace unos momentos';
    }
  }

  String _getExpirationMessage(int days, int totalHours) {
    final remainingHours = totalHours % 24;
    if (days > 0 && remainingHours > 0) {
      return 'El plazo de edición expiró hace $days día${days > 1 ? 's' : ''} y $remainingHours hora${remainingHours > 1 ? 's' : ''}';
    } else if (days > 0) {
      return 'El plazo de edición expiró hace $days día${days > 1 ? 's' : ''}';
    } else if (remainingHours > 0) {
      return 'El plazo de edición expiró hace $remainingHours hora${remainingHours > 1 ? 's' : ''}';
    } else {
      return 'El plazo de edición expiró recientemente';
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hoursSinceCreation = now.difference(widget.report.createdAt).inHours;
    final canEdit = hoursSinceCreation <= 24;
    final reportService = Provider.of<ReportService>(context);
    
    // Calcular cuándo expiró el plazo de edición
    final expirationTime = widget.report.createdAt.add(const Duration(hours: 24));
    final hoursSinceExpiration = now.difference(expirationTime).inHours;
    final daysSinceExpiration = now.difference(expirationTime).inDays;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar Reporte'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              if (!canEdit)
                Card(
                  color: Colors.amberAccent,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Este reporte ya no puede ser editado (límite de 24 horas).',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Creado: ${_formatDateTime(widget.report.createdAt)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        Text(
                          expirationTime.isBefore(now)
                              ? _getExpirationMessage(daysSinceExpiration, hoursSinceExpiration)
                              : 'Puedes editar hasta: ${expirationTime.day}/${expirationTime.month}/${expirationTime.year} a las ${expirationTime.hour.toString().padLeft(2, '0')}:${expirationTime.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              // Tipo de Reporte
              DropdownButtonFormField<String>(
                initialValue: _selectedType,
                items: _reportTypes.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(_getTypeLabel(type)),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedType = value!;
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'Tipo de Incidente',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // Título
              AuthTextField(
                label: 'Título del Reporte',
                icon: Icons.title,
                controller: _titleController,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor ingresa un título';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Descripción
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor ingresa una descripción';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Ubicación
              AuthTextField(
                label: 'Ubicación',
                icon: Icons.location_on,
                controller: _locationController,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor ingresa la ubicación';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              LoadingButton(
                text: 'Actualizar Reporte',
                onPressed: canEdit
                    ? _updateReport
                    : () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Edición no permitida después de 24 horas')),
                        );
                      },
                isLoading: reportService.isLoading,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }
}