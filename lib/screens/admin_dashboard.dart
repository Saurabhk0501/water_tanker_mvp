import 'package:flutter/material.dart';
import '../models/app_user.dart';

class AdminDashboard extends StatelessWidget {
  final AppUser user;

  const AdminDashboard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Admin dashboard removed'),
      ),
    );
  }
}