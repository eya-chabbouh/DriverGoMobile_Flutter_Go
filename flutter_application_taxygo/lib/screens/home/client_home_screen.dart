import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../client/client_history_screen.dart';
import '../../config/api_config.dart';
import '../client/client_profile_screen.dart';
import '../client/reservation_screen.dart';
import '../client/client_notifications_screen.dart';

class ClientHomeScreen extends StatefulWidget {
  const ClientHomeScreen({super.key});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  int unreadCount = 0;

  @override
  void initState() {
    super.initState();

    loadUnreadCount();
  }

  Future<void> loadUnreadCount() async {
    final prefs = await SharedPreferences.getInstance();

    final userId = prefs.getInt("user_id");

    if (userId == null) return;

    final response = await http.get(
      Uri.parse(
        "${ApiConfig.baseUrl}/notifications/unread-count?user_id=$userId",
      ),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      setState(() {
        unreadCount = data["count"] ?? 0;
      });
    }
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.clear();

    if (!context.mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, "/login", (route) => false);
  }

  Future<int?> getClientId() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getInt("user_id");
  }

  void openProfile(BuildContext context) {
    Navigator.push(
      context,

      MaterialPageRoute(builder: (_) => const ClientProfileScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),

      appBar: AppBar(
        automaticallyImplyLeading: false,

        elevation: 0,

        backgroundColor: const Color(0xFFFAFAFA),

        title: const Text(
          "Accueil",

          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),

        actions: [
          // 🔔 NOTIFICATIONS AVEC BADGE
          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_rounded,

                  color: Colors.orange,
                ),

                onPressed: () async {
                  await Navigator.push(
                    context,

                    MaterialPageRoute(
                      builder: (_) => const ClientNotificationsScreen(),
                    ),
                  );

                  // actualiser compteur

                  loadUnreadCount();
                },
              ),

              if (unreadCount > 0)
                Positioned(
                  right: 8,

                  top: 8,

                  child: Container(
                    padding: const EdgeInsets.all(5),

                    decoration: const BoxDecoration(
                      color: Colors.red,

                      shape: BoxShape.circle,
                    ),

                    child: Text(
                      unreadCount.toString(),

                      style: const TextStyle(
                        color: Colors.white,

                        fontSize: 11,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          // 👤 PROFILE
          IconButton(
            icon: const Icon(Icons.person_rounded, color: Colors.blue),

            onPressed: () => openProfile(context),
          ),

          // 🚪 LOGOUT
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.black87),

            onPressed: () => _logout(context),
          ),
        ],
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(20),

                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.blue, Color(0xFF1565C0)],
                  ),

                  borderRadius: BorderRadius.circular(20),
                ),

                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      "Bienvenue 👋",

                      style: TextStyle(
                        color: Colors.white,

                        fontSize: 20,

                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    SizedBox(height: 5),

                    Text(
                      "Où souhaitez-vous aller aujourd'hui ?",

                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              Material(
                color: Colors.white,

                borderRadius: BorderRadius.circular(18),

                child: InkWell(
                  onTap: () async {
                    final id = await getClientId();

                    if (id == null) return;

                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (_) => ReservationScreen(clientId: id),
                      ),
                    );
                  },

                  child: Container(
                    padding: const EdgeInsets.all(18),

                    child: const Row(
                      children: [
                        Icon(Icons.local_taxi, color: Colors.blue),

                        SizedBox(width: 15),

                        Text(
                          "Réserver une course",

                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Material(
                color: Colors.white,

                borderRadius: BorderRadius.circular(18),

                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (_) => const ClientHistoryScreen(),
                      ),
                    );
                  },

                  child: Container(
                    padding: const EdgeInsets.all(18),

                    child: const Row(
                      children: [
                        Icon(Icons.history, color: Colors.blue),

                        SizedBox(width: 15),

                        Text(
                          "Historique de mes courses",

                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
