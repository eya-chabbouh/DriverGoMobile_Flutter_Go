import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ClientNotificationsScreen extends StatefulWidget {
  const ClientNotificationsScreen({super.key});

  @override
  State<ClientNotificationsScreen> createState() =>
      _ClientNotificationsScreenState();
}

class _ClientNotificationsScreenState extends State<ClientNotificationsScreen> {
  List notifications = [];

  @override
  void initState() {
    super.initState();

    loadNotifications();
  }

  Future<void> loadNotifications() async {
    final prefs = await SharedPreferences.getInstance();

    final userId = prefs.getInt("user_id");

    final response = await http.get(
      Uri.parse("${ApiConfig.baseUrl}/notifications?user_id=$userId"),
    );

    if (response.statusCode == 200) {
      setState(() {
        notifications = jsonDecode(response.body);
      });
    }
  }

  Future<void> markAsRead(int id) async {
    final response = await http.patch(
      Uri.parse("${ApiConfig.baseUrl}/notifications/$id/read"),
    );

    print("READ RESPONSE : ${response.body}");

    if (response.statusCode == 200) {
      await loadNotifications();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Notifications")),

      body: notifications.isEmpty
          ? const Center(child: Text("Aucune notification"))
          : ListView.builder(
              itemCount: notifications.length,

              itemBuilder: (context, index) {
                final notif = notifications[index];

                // IMPORTANT :
                // on utilise is_read de la DB

                bool isRead = notif["is_read"] ?? false;

                return Card(
                  margin: const EdgeInsets.all(10),

                  color: isRead ? Colors.white : Colors.blue.shade50,

                  child: ListTile(
                    leading: Stack(
                      children: [
                        Icon(
                          Icons.notifications,

                          color: isRead ? Colors.grey : Colors.orange,
                        ),

                        // POINT ROUGE SI NON LU
                        if (!isRead)
                          Positioned(
                            right: 0,

                            top: 0,

                            child: Container(
                              width: 10,

                              height: 10,

                              decoration: const BoxDecoration(
                                color: Colors.red,

                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),

                    title: Text(
                      notif["title"],

                      style: TextStyle(
                        fontWeight: isRead
                            ? FontWeight.normal
                            : FontWeight.bold,
                      ),
                    ),

                    subtitle: Text(notif["message"]),

                    onTap: () async {
                      if (!isRead) {
                        await markAsRead(notif["id"]);
                      }
                    },
                  ),
                );
              },
            ),
    );
  }
}
