// Package: com.muhammedsalah.kurdjavaide
// App: Kurd Java IDE
// Created by Muhammed Salah

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui/editor_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final isDark = prefs.getBool('is_dark_mode') ?? true;
  final isKurdish = prefs.getBool('is_kurdish_locale') ?? false;
  final fontSize = prefs.getDouble('editor_font_size') ?? 14.0;

  runApp(
    KurdJavaIdeApp(
      initialDarkMode: isDark,
      initialKurdish: isKurdish,
      initialFontSize: fontSize,
    ),
  );
}

class KurdJavaIdeApp extends StatefulWidget {
  final bool initialDarkMode;
  final bool initialKurdish;
  final double initialFontSize;

  const KurdJavaIdeApp({
    super.key,
    required this.initialDarkMode,
    required this.initialKurdish,
    required this.initialFontSize,
  });

  @override
  State<KurdJavaIdeApp> createState() => _KurdJavaIdeAppState();
}

class _KurdJavaIdeAppState extends State<KurdJavaIdeApp> {
  late bool _isDarkMode;
  late bool _isKurdish;
  late double _fontSize;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
    _isKurdish = widget.initialKurdish;
    _fontSize = widget.initialFontSize;
  }

  Future<void> _toggleTheme() async {
    setState(() => _isDarkMode = !_isDarkMode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_dark_mode', _isDarkMode);
  }

  Future<void> _toggleLanguage() async {
    setState(() => _isKurdish = !_isKurdish);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_kurdish_locale', _isKurdish);
  }

  Future<void> _updateFontSize(double newSize) async {
    final clamped = newSize.clamp(7.0, 24.0);
    setState(() => _fontSize = clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('editor_font_size', clamped);
  }

  ThemeData _buildVsCodeDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF1E1E1E),
      primaryColor: const Color(0xFF007ACC),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF007ACC),
        secondary: Color(0xFF4EC9B0),
        surface: Color(0xFF252526),
        error: Color(0xFFF14C4C),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF181818),
        foregroundColor: Color(0xFFD4D4D4),
        elevation: 0,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: Color(0xFF252526),
      ),
      dividerColor: const Color(0xFF333333),
    );
  }

  ThemeData _buildVsCodeLightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFFFFFFF),
      primaryColor: const Color(0xFF007ACC),
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF007ACC),
        secondary: Color(0xFF098658),
        surface: Color(0xFFF3F3F3),
        error: Color(0xFFD32F2F),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF3F3F3),
        foregroundColor: Color(0xFF1E1E1E),
        elevation: 0,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: Color(0xFFF8F8F8),
      ),
      dividerColor: const Color(0xFFE5E5E5),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kurd IDE',
      debugShowCheckedModeBanner: false,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: _buildVsCodeLightTheme(),
      darkTheme: _buildVsCodeDarkTheme(),
      home: SplashScreen(
        isDarkMode: _isDarkMode,
        isKurdish: _isKurdish,
        fontSize: _fontSize,
        onToggleTheme: _toggleTheme,
        onToggleLanguage: _toggleLanguage,
        onChangeFontSize: _updateFontSize,
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  final bool isDarkMode;
  final bool isKurdish;
  final double fontSize;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLanguage;
  final ValueChanged<double> onChangeFontSize;

  const SplashScreen({
    super.key,
    required this.isDarkMode,
    required this.isKurdish,
    required this.fontSize,
    required this.onToggleTheme,
    required this.onToggleLanguage,
    required this.onChangeFontSize,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1800), () {
      if (mounted && !_navigated) {
        setState(() => _navigated = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_navigated) {
      return EditorScreen(
        isDarkMode: widget.isDarkMode,
        isKurdish: widget.isKurdish,
        fontSize: widget.fontSize,
        onToggleTheme: widget.onToggleTheme,
        onToggleLanguage: widget.onToggleLanguage,
        onChangeFontSize: widget.onChangeFontSize,
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF181818),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SizedBox(height: 32),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: const Color(0xFF007ACC),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '{J}',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Kurd IDE',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '100% Offline Pure-Dart Java Compiler & Runtime',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF9CDCFE),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF007ACC)),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 32.0),
              child: Column(
                children: const [
                  Text(
                    'Created by Muhammed Salah',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFD4D4D4),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'com.muhammedsalah.kurdide',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: Color(0xFF858585),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
