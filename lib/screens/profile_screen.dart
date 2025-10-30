import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/loading_button.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _photoUrlController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    final authService = Provider.of<AuthService>(context, listen: false);
    _nameController.text = authService.currentUser?.name ?? ''; 
    _phoneController.text = authService.currentUser?.phone ?? '';
    _photoUrlController.text = authService.currentUser?.profileImage ?? '';
  }

  void _toggleEdit() {
    setState(() {
      _isEditing = !_isEditing;
    });
  }

  void _updateProfile() async {
    if (_formKey.currentState!.validate()) {
      final authService = Provider.of<AuthService>(context, listen: false);
      final error = await authService.updateProfile(
        _nameController.text,
        _phoneController.text.isEmpty ? null : _phoneController.text,
        profileImage: _photoUrlController.text.isEmpty ? null : _photoUrlController.text,
      );

      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil actualizado exitosamente')),
        );
        _toggleEdit();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Perfil'),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.close : Icons.edit),
            onPressed: _toggleEdit,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              Consumer<AuthService>(
                builder: (_, auth, __) {
                  final photo = auth.currentUser?.profileImage;
                  return CircleAvatar(
                    radius: 50,
                    backgroundImage: (photo != null && photo.isNotEmpty)
                        ? NetworkImage(photo)
                        : null,
                    child: (photo == null || photo.isEmpty)
                        ? const Icon(Icons.person, size: 50)
                        : null,
                  );
                },
              ),
              const SizedBox(height: 16),
              
              AuthTextField(
                label: 'Nombre',
                icon: Icons.person,
                controller: _nameController,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor ingresa tu nombre';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              AuthTextField(
                label: 'Email',
                icon: Icons.email,
                keyboardType: TextInputType.emailAddress,
                controller: TextEditingController(text: authService.currentUser?.email ?? ''), 
              ),
              const SizedBox(height: 16),
              
              AuthTextField(
                label: 'Teléfono',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                controller: _phoneController,
              ),
              const SizedBox(height: 16),
              AuthTextField(
                label: 'URL de foto (opcional)',
                icon: Icons.image,
                controller: _photoUrlController,
              ),
              const SizedBox(height: 32),
              
              if (_isEditing) ...[
                LoadingButton(
                  text: 'Guardar Cambios',
                  onPressed: _updateProfile,
                  isLoading: authService.isLoading,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: _toggleEdit,
                  child: const Text('Cancelar'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _photoUrlController.dispose();
    super.dispose();
  }
}