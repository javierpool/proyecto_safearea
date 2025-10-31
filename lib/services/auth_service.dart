import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import 'notification_service.dart';
import 'local_notification_listener.dart';
import 'chat_service.dart'; 

class AuthService with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  UserModel? _currentUser; 
  bool _isLoading = false;
  StreamSubscription<DocumentSnapshot>? _userSubscription;

  UserModel? get currentUser => _currentUser; 
  bool get isLoading => _isLoading;

  AuthService() {
    _loadCurrentUser();
    // Escuchar cambios de autenticación de Firebase
    _auth.authStateChanges().listen((User? user) {
      if (user == null) {
        _stopListeningToUser();
        _currentUser = null;
        notifyListeners();
      } else {
        _startListeningToUser(user.uid);
      }
    });
  }

  /// Cargar usuario desde SharedPreferences (para inicio rápido)
  Future<void> _loadCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    
    if (userId != null) {
      try {
        final userDoc = await _firestore.collection('users').doc(userId).get();
        if (userDoc.exists && userDoc.data() != null) {
          _currentUser = UserModel.fromMap(userDoc.data()!); 
          notifyListeners();
          // Iniciar listener para sincronización en tiempo real
          _startListeningToUser(userId);
        }
      } catch (e) {
        debugPrint('Error cargando usuario: $e');
      }
    }
  }

  /// Iniciar listener para sincronización en tiempo real del usuario
  void _startListeningToUser(String userId) {
    _stopListeningToUser(); // Cancelar listener anterior si existe
    
    _userSubscription = _firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .listen(
      (DocumentSnapshot doc) {
        if (doc.exists && doc.data() != null) {
          try {
            final updatedUser = UserModel.fromMap(doc.data() as Map<String, dynamic>);
            // Solo actualizar si el rol cambió o si es la primera carga
            if (_currentUser == null || _currentUser!.role != updatedUser.role || _currentUser!.id != updatedUser.id) {
              _currentUser = updatedUser;
              debugPrint('Usuario sincronizado desde Firebase. Rol: ${updatedUser.role}');
              notifyListeners();
            } else {
              // Actualizar otros campos que puedan haber cambiado
              _currentUser = updatedUser;
              notifyListeners();
            }
          } catch (e) {
            debugPrint('Error parseando usuario desde Firebase: $e');
          }
        }
      },
      onError: (error) {
        debugPrint('Error en listener de usuario: $error');
      },
    );
  }

  /// Detener listener del usuario
  void _stopListeningToUser() {
    _userSubscription?.cancel();
    _userSubscription = null;
  }

  /// Recargar usuario desde Firebase (útil después de cambios)
  Future<void> refreshCurrentUser() async {
    if (_currentUser == null) return;
    
    try {
      final userDoc = await _firestore.collection('users').doc(_currentUser!.id).get();
      if (userDoc.exists && userDoc.data() != null) {
        _currentUser = UserModel.fromMap(userDoc.data()!);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error refrescando usuario: $e');
    }
  }

  @override
  void dispose() {
    _stopListeningToUser();
    super.dispose();
  }

  Future<String?> register(String email, String password, String name, String? phone) async {
    try {
      _isLoading = true;
      notifyListeners();

      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = UserModel(
        id: userCredential.user!.uid,
        email: email,
        name: name,
        phone: phone,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('users').doc(user.id).set(user.toMap());

      _currentUser = user;
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userId', user.id);

      // Iniciar listener para sincronización en tiempo real del rol
      _startListeningToUser(user.id);

      // Finalizar registro inmediatamente (no esperar inicializaciones pesadas)
      _isLoading = false;
      notifyListeners();

      // Inicializar servicios en segundo plano (no bloquean el registro)
      _initializeServicesInBackground(user.id);

      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return e.message;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Error inesperado: $e';
    }
  }

  Future<String?> login(String email, String password) async {
    try {
      _isLoading = true;
      notifyListeners();

      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = userCredential.user!.uid;
      final userDocRef = _firestore.collection('users').doc(uid);
      final userDoc = await userDocRef.get();

      if (!userDoc.exists) {
        // Crear el documento del usuario si no existe
        final newUser = UserModel(
          id: uid,
          email: userCredential.user!.email ?? email,
          name: userCredential.user!.displayName ?? email.split('@').first,
          phone: userCredential.user!.phoneNumber,
          createdAt: DateTime.now(),
        );
        await userDocRef.set(newUser.toMap());
        _currentUser = newUser;
      } else {
        _currentUser = UserModel.fromMap(userDoc.data()!);
      }

      // Persistir usuario
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userId', _currentUser!.id);

      // Iniciar listener para sincronización en tiempo real del rol
      _startListeningToUser(_currentUser!.id);

      // Finalizar login inmediatamente (no esperar inicializaciones pesadas)
      _isLoading = false;
      notifyListeners();

      // Inicializar servicios en segundo plano (no bloquean el login)
      _initializeServicesInBackground(_currentUser!.id);

      return null;
    } on FirebaseAuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return e.message;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Error inesperado: $e';
    }
  }

  /// Inicializar servicios en segundo plano para no bloquear el login
  void _initializeServicesInBackground(String userId) {
    // Ejecutar en segundo plano sin bloquear
    Future.microtask(() async {
      try {
        // Inicializar notificaciones
        await NotificationService().initialize(userId);
        // Inicializar listener de notificaciones locales
        await LocalNotificationListener.instance.initialize(userId);
      } catch (e) {
        debugPrint('Error inicializando notificaciones: $e');
      }
      
      // Inicializar zonas predefinidas de chat
      try {
        final chatService = ChatService();
        await chatService.initializePredefinedZones();
      } catch (e) {
        debugPrint('Error inicializando zonas predefinidas: $e');
      }
    });
  }

  Future<void> logout() async {
    try {
      final userId = _currentUser?.id;
      await _auth.signOut();
      
      // Limpiar token de notificaciones
      if (userId != null) {
        try {
          await NotificationService().unsubscribe(userId);
        } catch (e) {
          debugPrint('Error limpiando notificaciones: $e');
        }
      }
      
      _currentUser = null;
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('userId');
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error al cerrar sesión: $e');
    }
  }

  Future<String?> updateProfile(String name, String? phone, {String? profileImage}) async {
    try {
      if (_currentUser == null) return 'No hay usuario logueado';

      final updatedUser = UserModel( 
        id: _currentUser!.id,
        email: _currentUser!.email,
        name: name,
        phone: phone,
        profileImage: profileImage ?? _currentUser!.profileImage,
        createdAt: _currentUser!.createdAt,
        role: _currentUser!.role, // RF-16: Mantener role
        isActive: _currentUser!.isActive, // RF-16: Mantener estado activo
      );

      await _firestore.collection('users').doc(_currentUser!.id).update({
        'name': name,
        'phone': phone,
        if (profileImage != null) 'profileImage': profileImage,
      });

      _currentUser = updatedUser;
      notifyListeners();
      return null;
    } catch (e) {
      return 'Error al actualizar perfil: $e';
    }
  }

  // Método para obtener usuario por ID
  Future<UserModel?> getUserById(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        return UserModel.fromMap(userDoc.data()!); 
      }
      return null;
    } catch (e) {
      debugPrint('Error getting user: $e');
      return null;
    }
  }

  // Método para actualizar último login
  Future<void> updateLastLogin() async {
    if (_currentUser != null) {
      await _firestore.collection('users').doc(_currentUser!.id).update({
        'lastLogin': DateTime.now(),
      });
    }
  }

  /// Cambiar el rol de un usuario (solo administradores)
  Future<String?> changeUserRole(String userId, String newRole) async {
    try {
      if (_currentUser == null || !_currentUser!.isAdmin) {
        return 'No tienes permisos para cambiar roles';
      }

      if (userId == _currentUser!.id) {
        return 'No puedes cambiar tu propio rol';
      }

      // Validar que el rol sea válido
      if (newRole != 'user' && newRole != 'admin') {
        return 'Rol inválido. Debe ser "user" o "admin"';
      }

      // Actualizar rol en Firestore
      await _firestore.collection('users').doc(userId).update({
        'role': newRole,
      });

      // El listener en tiempo real actualizará automáticamente el estado
      // Pero forzamos una actualización inmediata si es el usuario actual
      if (userId == _currentUser!.id) {
        await refreshCurrentUser();
      }

      debugPrint('Rol cambiado en Firebase: $userId -> $newRole');
      return null;
    } catch (e) {
      return 'Error al cambiar rol: $e';
    }
  }
}