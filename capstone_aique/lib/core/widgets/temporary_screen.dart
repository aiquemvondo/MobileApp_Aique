import 'package:flutter/material.dart';

import 'app_header.dart';
import 'app_drawer.dart';

class TemporaryScreen extends StatelessWidget {
  final String title;

  const TemporaryScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(username: 'Jessy'),

      drawer: const AppDrawer(username: 'Jessy', email: 'jessy@example.com'),

      body: Center(
        child: Text(
          title,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
