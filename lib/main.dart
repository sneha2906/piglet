import 'package:flutter/material.dart';
// This relative import looks directly into your screens folder
import 'screens/home_screen.dart'; 

void main() {
  runApp(const PigletApp());
}

class PigletApp extends StatelessWidget {
  const PigletApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Piglet',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFFF1AD)),
        useMaterial3: true,
      ),
      
      home: HomeScreen(), 
    );
  }
}