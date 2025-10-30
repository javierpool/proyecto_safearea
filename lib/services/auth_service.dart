import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart'; 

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

      _isLoading = false;
      notifyListeners();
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

      // Persistir y finalizar
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userId', _currentUser!.id);

      _isLoading = false;
      notifyListeners();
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

  Future<void> logout() async {
    try {
      await _auth.signOut();
      _currentUser = null;
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('userId');
      
      notifyListeners();
    } catch (e) {
      print('Error al cerrar sesión: $e');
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
      print('Error getting user: $e');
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