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

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final canEdit = now.difference(widget.report.createdAt).inHours <= 24;
    final reportService = Provider.of<ReportService>(context);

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
                const Card(
                  color: Colors.amberAccent,
                  child: Padding(
                    padding: EdgeInsets.all(12.0),
                    child: Text(
                      'Este reporte ya no puede ser editado (límite de 24 horas).',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              // Tipo de Reporte
              DropdownButtonFormField<String>(
                value: _selectedType,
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