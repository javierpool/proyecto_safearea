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

  UserModel? get currentUser => _currentUser; 
  bool get isLoading => _isLoading;

  AuthService() {
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    
    if (userId != null) {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        _currentUser = UserModel.fromMap(userDoc.data()!); 
        notifyListeners();
      }
    }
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
}