import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'UsbScreen.dart';

void main() {
  // Riverpod 전체 감싸기
  runApp(const ProviderScope(child: PitchComApp()));
}

class PitchComApp extends StatelessWidget {
  const PitchComApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PitchCom USB Demo',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const UsbScreen(),
    );
  }
}