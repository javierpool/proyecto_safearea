import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios')),
      body: StreamBuilder(
        stream: FirebaseFirestore.instance.collection('users').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('No hay usuarios'));
          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 0),
            itemBuilder: (context, index) {
              final u = docs[index].data() as Map<String, dynamic>;
              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: (u['profileImage'] != null && (u['profileImage'] as String).isNotEmpty)
                      ? NetworkImage(u['profileImage'])
                      : null,
                  child: (u['profileImage'] == null || (u['profileImage'] as String).isEmpty)
                      ? const Icon(Icons.person)
                      : null,
                ),
                title: Text(u['name'] ?? 'Usuario'),
                subtitle: Text(u['email'] ?? ''),
              );
            },
          );
        },
      ),
    );
  }
}


