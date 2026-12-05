import 'package:flutter/material.dart';

import 'presentation/presentation.dart';

void main() {
  runApp(const OmranCustomerApp());
}

class OmranCustomerApp extends StatelessWidget {
  const OmranCustomerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'عمران',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const Scaffold(body: Center(child: Text('عمران'))),
    );
  }
}
