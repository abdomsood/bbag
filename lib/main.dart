import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'scr/login_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // على Windows / Linux / macOS نستعمل sqflite عبر FFI
  if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  runApp(const TravelBagsApp());
}

class TravelBagsApp extends StatelessWidget {
  const TravelBagsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'متجر الحقائب',
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF7F7FC),
        fontFamily: 'Cairo',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A1A1D),
          primary: const Color(0xFF0F0F12),
        ),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
