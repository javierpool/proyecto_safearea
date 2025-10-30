import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Notificaciones'),
            value: _notifications,
            onChanged: (v) => setState(() => _notifications = v),
          ),
          const ListTile(
            title: Text('Versión'),
            subtitle: Text('0.1.0'),
          ),
        ],
      ),
    );
  }
}


