import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/report_model.dart';

class ReportService with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = false;
  String _selectedFilter = 'todos';
  String _selectedStatus = 'todos';

  bool get isLoading => _isLoading;
  String get selectedFilter => _selectedFilter;
  String get selectedStatus => _selectedStatus;

  // RF-05: Crear reporte
  Future<String?> createReport({
    required String userId,
    required String type,
    required String title,
    required String description,
    required String location,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final docRef = _firestore.collection('reports').doc();
      final report = Report(
        id: docRef.id,
        userId: userId,
        type: type,
        title: title,
        description: description,
        location: location,
        status: 'activo',
        images: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        verifiedBy: [],
        isActive: true,
      );

      await docRef.set(report.toMap());

      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Error al crear reporte: $e';
    }
  }

  // RF-08: Editar reporte
  Future<String?> updateReport(Report report) async {
    try {
      _isLoading = true;
      notifyListeners();

      // RN-03: Solo permitir edición dentro de las primeras 24 horas
      final now = DateTime.now();
      final hoursSinceCreation = now.difference(report.createdAt).inHours;
      if (hoursSinceCreation > 24) {
        _isLoading = false;
        notifyListeners();
        return 'Solo puedes editar el reporte dentro de las primeras 24 horas de creado';
      }

      final updatedReport = report.copyWith(
        updatedAt: DateTime.now(),
      );

      await _firestore.collection('reports').doc(report.id).update(updatedReport.toMap());

      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Error al actualizar reporte: $e';
    }
  }

  // RF-07: Cambiar estado
  Future<String?> changeReportStatus(String reportId, String newStatus) async {
    try {
      await _firestore.collection('reports').doc(reportId).update({
        'status': newStatus,
        // Mantener formato ISO como en toMap()
        'updatedAt': DateTime.now().toIso8601String(),
      });
      return null;
    } catch (e) {
      return 'Error al cambiar estado: $e';
    }
  }

  // RF-09: Obtener reportes con filtros
  Stream<QuerySnapshot> getReports({String? typeFilter, String? statusFilter}) {
    CollectionReference reportsRef = _firestore.collection('reports');
    
    Query query = reportsRef.where('isActive', isEqualTo: true);

    if (typeFilter != null && typeFilter != 'todos') {
      query = query.where('type', isEqualTo: typeFilter);
    }

    if (statusFilter != null && statusFilter != 'todos') {
      query = query.where('status', isEqualTo: statusFilter);
    }

    return query.orderBy('createdAt', descending: true).snapshots();
  }

  // Obtener reportes de un usuario específico
  Stream<QuerySnapshot> getUserReports(String userId) {
    return _firestore
        .collection('reports')
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Obtener un reporte por ID
  Future<Report?> getReportById(String reportId) async {
    try {
      final doc = await _firestore.collection('reports').doc(reportId).get();
      if (doc.exists) {
        return Report.fromMap(doc.data()!);
      }
      return null;
    } catch (e) {
      print('Error getting report: $e');
      return null;
    }
  }

  // Cambiar filtros
  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  void setStatusFilter(String status) {
    _selectedStatus = status;
    notifyListeners();
  }

  // RF-17: Eliminación lógica de reportes
  Future<String?> softDeleteReport(String reportId) async {
    try {
      await _firestore.collection('reports').doc(reportId).update({
        'isActive': false,
        'updatedAt': DateTime.now().toIso8601String(),
      });
      return null;
    } catch (e) {
      return 'Error al eliminar reporte: $e';
    }
  }

  // Utilidad: crear reportes de prueba para un usuario
  Future<String?> seedSampleReports({required String userId}) async {
    try {
      const types = ['robo', 'incendio', 'emergencia', 'accidente', 'otro'];
      for (final type in types) {
        final docRef = _firestore.collection('reports').doc();
        final now = DateTime.now();
        final report = Report(
          id: docRef.id,
          userId: userId,
          type: type,
          title: 'Reporte de $type en Tacna',
          description: 'Reporte de prueba tipo $type generado para pruebas.',
          location: 'Tacna, Tacna, Tacna',
          status: 'activo',
          images: [],
          createdAt: now,
          updatedAt: now,
          verifiedBy: [],
          isActive: true,
        );
        await docRef.set(report.toMap());
      }
      return null;
    } catch (e) {
      return 'Error al sembrar reportes: $e';
    }
  }
}