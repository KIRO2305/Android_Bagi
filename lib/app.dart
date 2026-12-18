import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/theme_store.dart';
import 'screens/courier_screen.dart';
import 'theme/app_theme.dart';

class CampusApp extends StatelessWidget {
  const CampusApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Campus Courier',
    debugShowCheckedModeBanner: false,
    theme: campusTheme(Brightness.light),
    darkTheme: campusTheme(Brightness.dark),
    themeMode: context.watch<ThemeStore>().isDark
        ? ThemeMode.dark
        : ThemeMode.light,
    home: const CourierScreen(),
  );
}
