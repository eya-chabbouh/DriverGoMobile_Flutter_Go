import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';
import 'register_choice_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool obscure = true;

  String? accountMessage;
  bool showAccountMessage = false;

  Timer? resetTimer;

  Future<void> login() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Remplir tous les champs")));
      return;
    }

    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/auth/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": emailController.text.trim(),
          "password": passwordController.text.trim(),
        }),
      );

      final data = jsonDecode(response.body);

      if (!mounted) return;

      //  LOGIN SUCCESS
      if (response.statusCode == 200) {
        final prefs = await SharedPreferences.getInstance();

        await prefs.setString("token", data["token"]);
        await prefs.setString("role", data["user"]["role"]);
        await prefs.setInt("user_id", data["user"]["id"]);

        setState(() {
          showAccountMessage = false;
          accountMessage = null;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Connexion réussie"),
            backgroundColor: Colors.green,
          ),
        );

        if (data["user"]["role"] == "client") {
          Navigator.pushReplacementNamed(context, "/home_client");
        } else {
          Navigator.pushReplacementNamed(context, "/home_driver");
        }

        return;
      }

      //  ERROR HANDLING
      final message = data["message"] ?? data["error"] ?? "Erreur login";
      final code = data["code"];

      if (code != null) {
        String msg;

        switch (code) {
          // 🔴 COMPTE USER
          case "ACCOUNT_DISABLED":
            msg = "Compte désactivé par l'administrateur";
            break;

          case "ACCOUNT_PENDING":
            msg = "Votre compte est en attente de validation";
            break;

          case "ACCOUNT_REJECTED":
            msg = "Votre compte a été refusé par l'administrateur";
            break;

          // 🚗 CHAUFFEUR
          case "DRIVER_PENDING":
            msg = "Votre dossier chauffeur est en attente de validation";
            break;

          case "DRIVER_REJECTED":
            msg = "Votre dossier chauffeur a été refusé";
            break;

          default:
            msg = message;
        }

        setState(() {
          accountMessage = msg;
          showAccountMessage = true;
        });

        resetTimer?.cancel();
        resetTimer = Timer(const Duration(seconds: 3), () {
          if (!mounted) return;

          setState(() {
            showAccountMessage = false;
            accountMessage = null;
          });
        });

        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Erreur serveur")));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    resetTimer?.cancel();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const SizedBox(height: 80),

              const Icon(
                Icons.local_taxi_rounded,
                size: 60,
                color: Colors.amber,
              ),

              const SizedBox(height: 20),

              const Text(
                "Taxy Go",
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              // 🔥 MESSAGE
              if (showAccountMessage)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 15),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber),
                  ),
                  child: Text(
                    accountMessage ?? "",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: "Email"),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: passwordController,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: "Mot de passe",
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() => obscure = !obscure);
                    },
                  ),
                ),
              ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: isLoading ? null : login,
                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Se connecter"),
                ),
              ),

              const SizedBox(height: 15),

              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const RegisterChoiceScreen(),
                    ),
                  );
                },
                child: const Text("Créer un compte"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
