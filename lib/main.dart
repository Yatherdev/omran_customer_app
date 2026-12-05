import 'package:flutter/material.dart';

void main() {
  runApp(const OmranApp());
}

class OmranApp extends StatelessWidget {
  const OmranApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'عمران',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8A5B38)),
      ),
      home: const Scaffold(body: Center(child: Text('عمران'))),
    );
  }
}
