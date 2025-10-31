import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  // RF-16: Cambiar estado activo/inactivo de un usuario
  Future<void> _toggleUserStatus(BuildContext context, String userId, bool currentStatus) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'isActive': !currentStatus,
      });
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currentStatus 
                ? 'Usuario desactivado' 
                : 'Usuario activado',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cambiar estado: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final authService = Provider.of<AuthService>(context);
    final currentUser = authService.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de Usuarios'),
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('No hay usuarios'));
          }

          // RF-16: Separar usuarios activos e inactivos
          final activeUsers = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
          final inactiveUsers = <QueryDocumentSnapshot<Map<String, dynamic>>>[];

          for (final doc in docs) {
            final data = doc.data();
            final isActive = data['isActive'] ?? true;
            if (isActive) {
              activeUsers.add(doc);
            } else {
              inactiveUsers.add(doc);
            }
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Usuarios activos
              if (activeUsers.isNotEmpty) ...[
                Text(
                  'Usuarios Activos (${activeUsers.length})',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ...activeUsers.map((doc) => _buildUserTile(
                  context: context,
                  doc: doc,
                  currentUser: currentUser,
                  onToggleStatus: _toggleUserStatus,
                  colorScheme: colorScheme,
                  theme: theme,
                )),
                const SizedBox(height: 24),
              ],

              // Usuarios inactivos
              if (inactiveUsers.isNotEmpty) ...[
                Text(
                  'Usuarios Inactivos (${inactiveUsers.length})',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                ...inactiveUsers.map((doc) => _buildUserTile(
                  context: context,
                  doc: doc,
                  currentUser: currentUser,
                  onToggleStatus: _toggleUserStatus,
                  colorScheme: colorScheme,
                  theme: theme,
                )),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildUserTile({
    required BuildContext context,
    required QueryDocumentSnapshot<Map<String, dynamic>> doc,
    required UserModel? currentUser,
    required Function(BuildContext, String, bool) onToggleStatus,
    required ColorScheme colorScheme,
    required ThemeData theme,
  }) {
    final u = doc.data();
    final userId = doc.id;
    final isActive = u['isActive'] ?? true;
    final role = u['role'] ?? 'user';
    final isCurrentUser = currentUser?.id == userId;
    final isAdmin = currentUser?.isAdmin ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isActive 
          ? colorScheme.surface 
          : colorScheme.surfaceContainerHighest,
      child: ListTile(
        leading: Stack(
          children: [
            CircleAvatar(
              backgroundImage: (u['profileImage'] != null && 
                  (u['profileImage'] as String).isNotEmpty)
                  ? NetworkImage(u['profileImage'])
                  : null,
              child: (u['profileImage'] == null || 
                  (u['profileImage'] as String).isEmpty)
                  ? const Icon(Icons.person)
                  : null,
            ),
            // RF-16: Indicador de estado
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: isActive ? Colors.green : Colors.grey,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.surface,
                    width: 2,
                  ),
                ),
              ),
            ),
          ],
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                u['name'] ?? 'Usuario',
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  decoration: isActive ? null : TextDecoration.lineThrough,
                ),
              ),
            ),
            if (role == 'admin')
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Admin',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(u['email'] ?? ''),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  isActive ? Icons.check_circle : Icons.cancel,
                  size: 14,
                  color: isActive ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 4),
                Text(
                  isActive ? 'Activo' : 'Inactivo',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isActive ? Colors.green : Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
        trailing: !isCurrentUser && isAdmin
            ? IconButton(
                icon: Icon(
                  isActive ? Icons.block : Icons.check_circle,
                  color: isActive ? Colors.orange : Colors.green,
                ),
                tooltip: isActive ? 'Desactivar usuario' : 'Activar usuario',
                onPressed: () => onToggleStatus(context, userId, isActive),
              )
            : null,
      ),
    );
  }
}


