import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'screen/UsbScreen.dart';
import 'package:flutter/material.dart';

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
      theme: buildAppTheme(),
      home: const UsbScreen(),
    );
  }

  ThemeData buildAppTheme() {
    return ThemeData(
      useMaterial3: true,
      colorSchemeSeed: Colors.indigo,
      visualDensity: VisualDensity.comfortable,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(120, 44),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      textTheme: const TextTheme(
        titleLarge: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}