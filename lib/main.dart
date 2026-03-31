import 'package:flutter/material.dart';
import 'package:projectlab2/screens/home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Fair Participation App',
      home: const HomeScreen(title: 'Fair Participation App'),
    );
  }
}