import 'package:flutter/material.dart';
import '../models/app_user.dart';

class BookTankerScreen extends StatelessWidget {
  final AppUser user;

  const BookTankerScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Old booking screen removed'),
      ),
    );
  }
}