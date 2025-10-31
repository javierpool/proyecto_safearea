class UserModel {
  final String id;
  final String email;
  final String name;
  final String? phone;
  final String? profileImage;
  final DateTime createdAt;
  final String role; // 'user' o 'admin'
  final bool isActive; // RF-16: Estado activo/inactivo

  UserModel({
    required this.id,
    required this.email,
    required this.name,
    this.phone,
    this.profileImage,
    required this.createdAt,
    this.role = 'user', // Por defecto es usuario normal
    this.isActive = true, // RF-16: Por defecto activo
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'phone': phone,
      'profileImage': profileImage,
      'createdAt': createdAt.toIso8601String(),
      'role': role,
      'isActive': isActive, // RF-16
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      email: map['email'],
      name: map['name'],
      phone: map['phone'],
      profileImage: map['profileImage'],
      createdAt: DateTime.parse(map['createdAt']),
      role: map['role'] ?? 'user', // Compatibilidad: si no tiene role, es 'user'
      isActive: map['isActive'] ?? true, // RF-16: Compatibilidad, por defecto activo
    );
  }

  /// Verificar si el usuario es administrador
  bool get isAdmin => role == 'admin';

  /// Verificar si el usuario puede moderar (es admin o tiene permisos especiales)
  bool canModerate() => isAdmin;

  /// Crear una copia del usuario con nuevos valores
  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? phone,
    String? profileImage,
    DateTime? createdAt,
    String? role,
    bool? isActive,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      profileImage: profileImage ?? this.profileImage,
      createdAt: createdAt ?? this.createdAt,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
    );
  }
}