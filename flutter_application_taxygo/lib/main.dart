import 'package:flutter/material.dart';
import 'screens/auth/login_screen.dart';

// 👉 pages à créer après
import 'screens/home/client_home_screen.dart';
import 'screens/home/driver_home_screen.dart';

void main() {
  runApp(const TaxyGo());
}

class TaxyGo extends StatelessWidget {
  const TaxyGo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Taxy Go',

      theme: ThemeData(primarySwatch: Colors.amber, useMaterial3: true),

      // 🚀 START APP
      home: const LoginScreen(),

      // 🚕 ROUTES APP (IMPORTANT)
      routes: {
        "/login": (_) => const LoginScreen(),

        "/home_client": (_) => const ClientHomeScreen(),

        "/home_driver": (_) => const DriverHomeScreen(),
      },
    );
  }
}
