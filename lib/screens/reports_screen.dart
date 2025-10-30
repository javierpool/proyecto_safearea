import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../models/report_model.dart';
import '../services/report_service.dart';
import '../widgets/report_card.dart';
import '../widgets/filter_chip.dart';
import 'add_report_screen.dart';
import 'report_detail_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final List<String> typeFilters = ['todos', 'robo', 'incendio', 'emergencia', 'accidente', 'otro'];
  final List<String> statusFilters = ['todos', 'activo', 'en_proceso', 'resuelto'];

  @override
  Widget build(BuildContext context) {
    final reportService = Provider.of<ReportService>(context);
    final auth = Provider.of<AuthService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reportes'),
        actions: [
          IconButton(
            tooltip: 'Crear datos de prueba',
            icon: const Icon(Icons.cloud_upload),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Sembrar datos de prueba'),
                  content: const Text('Se crearán 5 reportes (uno por tipo) con ubicación "Tacna, Tacna, Tacna". ¿Continuar?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
                    TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Crear')),
                  ],
                ),
              );
              if (confirm == true) {
                final err = await Provider.of<ReportService>(context, listen: false)
                    .seedSampleReports(userId: auth.currentUser!.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(err ?? 'Reportes de prueba creados')),
                  );
                }
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddReportScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Filtros por tipo
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tipo de Incidente:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: typeFilters.map((filter) {
                    return FilterChipWidget(
                      label: filter == 'todos' ? 'Todos' : _capitalize(filter),
                      selected: reportService.selectedFilter == filter,
                      onSelected: () {
                        reportService.setFilter(filter);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          
          // Filtros por estado
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Estado:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: statusFilters.map((status) {
                    return FilterChipWidget(
                      label: status == 'todos' ? 'Todos' : _capitalize(status.replaceAll('_', ' ')),
                      selected: reportService.selectedStatus == status,
                      onSelected: () {
                        reportService.setStatusFilter(status);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          const Divider(),
          
          // Lista de reportes
          Expanded(
            child: StreamBuilder(
              stream: reportService.getReports(
                typeFilter: reportService.selectedFilter == 'todos' ? null : reportService.selectedFilter,
                statusFilter: reportService.selectedStatus == 'todos' ? null : reportService.selectedStatus,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.report, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No hay reportes',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    final doc = snapshot.data!.docs[index];
                    final report = Report.fromMap(doc.data() as Map<String, dynamic>);
                    
                    final isOwner = auth.currentUser?.id == report.userId;
                    return ReportCard(
                      report: report,
                      maskLocation: !isOwner,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ReportDetailScreen(report: report),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddReportScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}