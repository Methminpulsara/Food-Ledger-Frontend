import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'state/app_controller.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.initialize();
  runApp(ChangeNotifierProvider.value(value: controller, child: const FoodLedgerApp()));
}

class FoodLedgerApp extends StatelessWidget {
  const FoodLedgerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FoodLedger',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF246B59), brightness: Brightness.light),
        scaffoldBackgroundColor: const Color(0xFFF6F8F7),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE5EAE7))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF246B59), width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF6F8F7),
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
        ),
      ),
      home: Consumer<AppController>(
        builder: (context, controller, _) {
          if (!controller.initialized) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return controller.isAuthenticated ? const MainShell() : const AuthScreen();
        },
      ),
    );
  }
}
