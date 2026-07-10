import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';

class ClientHistoryScreen extends StatefulWidget {
  const ClientHistoryScreen({super.key});

  @override
  State<ClientHistoryScreen> createState() => _ClientHistoryScreenState();
}

class _ClientHistoryScreenState extends State<ClientHistoryScreen> {
  List rides = [];

  // Filtre actif : "all", "pending", "accepted", "cancelled", "completed", ...
  String selectedFilter = "all";

  final List<Map<String, String>> filters = const [
    {"value": "all", "label": "Toutes"},
    {"value": "pending", "label": "En attente"},
    {"value": "accepted", "label": "Acceptée"},
    {"value": "cancelled", "label": "Annulée"},
    {"value": "completed", "label": "Terminée"},
  ];

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> createPayment(Map ride) async {
    try {
      final response = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/payments/create/${ride["id"]}"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "amount": double.parse(ride["price"].toString()),
          "method": "card",
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Paiement créé avec succès")),
        );

        print(data);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur paiement : ${response.body}")),
        );
      }
    } catch (e) {
      print("Erreur paiement : $e");

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Erreur serveur")));
    }
  }

  Future<void> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt("user_id");

    final response = await http.get(
      Uri.parse("${ApiConfig.baseUrl}/rides/client/$id"),
    );

    if (response.statusCode == 200) {
      setState(() {
        rides = jsonDecode(response.body);
      });
    }
  }

  // Applique le filtre sélectionné sur la liste des courses
  List get filteredRides {
    if (selectedFilter == "all") return rides;
    return rides.where((r) {
      final status = r["status"].toString().trim().toLowerCase();
      return status == selectedFilter;
    }).toList();
  }

  // Construit l'URL complète de la photo du chauffeur
  // Gère plusieurs formats possibles renvoyés par le backend :
  // "users/xxx.jpg", "storage/users/xxx.jpg", "/storage/users/xxx.jpg", ou une URL complète
  String? driverPhotoUrl(Map ride) {
    if (ride["driver_photo"] == null) return null;

    String photoPath = ride["driver_photo"].toString().trim();
    if (photoPath.isEmpty) return null;

    // URL déjà complète -> on la garde telle quelle
    if (photoPath.startsWith("http")) return photoPath;

    // Retire les slashs de début pour éviter les doublons "//"
    photoPath = photoPath.replaceFirst(RegExp(r'^/+'), '');

    // Retire un éventuel préfixe "storage/" déjà présent pour éviter
    // de se retrouver avec ".../storage/storage/users/xxx.jpg"
    if (photoPath.startsWith("storage/")) {
      photoPath = photoPath.replaceFirst("storage/", "");
    }

    return "${ApiConfig.baseUrl}/storage/$photoPath";
  }

  @override
  Widget build(BuildContext context) {
    final list = filteredRides;

    return Scaffold(
      appBar: AppBar(title: const Text("Mes courses")),
      body: Column(
        children: [
          // --- Barre de filtres ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: filters.map((f) {
                  final isSelected = selectedFilter == f["value"];
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f["label"]!),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          selectedFilter = f["value"]!;
                        });
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // --- Liste des courses ---
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text("Aucune course"))
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final r = list[index];
                      final status = r["status"]
                          .toString()
                          .trim()
                          .toLowerCase();
                      final can = canCancel(r["created_at"]);
                      final hasDriver = r["driver_id"] != null;
                      final photoUrl = driverPhotoUrl(r);

                      return Card(
                        margin: const EdgeInsets.all(10),
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // --- Infos chauffeur ---
                              if (hasDriver)
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 25,
                                      backgroundColor: Colors.grey[300],
                                      backgroundImage: photoUrl != null
                                          ? NetworkImage(photoUrl)
                                          : null,
                                      child: photoUrl == null
                                          ? const Icon(Icons.person)
                                          : null,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            r["driver_name"]?.toString() ??
                                                "Chauffeur",
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          if (r["driver_phone"] != null)
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.phone,
                                                  size: 14,
                                                  color: Colors.grey,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  r["driver_phone"].toString(),
                                                  style: const TextStyle(
                                                    color: Colors.grey,
                                                  ),
                                                ),
                                              ],
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                              const Divider(),

                              Text(
                                "Départ : ${r["pickup"]}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text("Destination : ${r["destination"]}"),
                              Text("Prix : ${r["price"]} DT"),
                              Text("Statut : ${r["status"]}"),

                              const SizedBox(height: 10),

                              Row(
                                children: [
                                  if (status == "accepted")
                                    ElevatedButton.icon(
                                      icon: const Icon(Icons.cancel),
                                      label: Text(
                                        can ? "Annuler" : "Annulation bloquée",
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: can
                                            ? Colors.red
                                            : Colors.grey,
                                        foregroundColor: Colors.white,
                                      ),
                                      onPressed: can
                                          ? () async {
                                              final response = await http.post(
                                                Uri.parse(
                                                  "${ApiConfig.baseUrl}/rides/${r["id"]}/cancel",
                                                ),
                                              );

                                              if (response.statusCode == 200) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  const SnackBar(
                                                    content: Text(
                                                      "Course annulée",
                                                    ),
                                                  ),
                                                );
                                                loadHistory();
                                              }
                                            }
                                          : null,
                                    ),
                                  if (r["status"] == "accepted")
                                    ElevatedButton.icon(
                                      icon: const Icon(Icons.payment),
                                      label: const Text("Payer"),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                      ),
                                      onPressed: () {
                                        createPayment(r);
                                      },
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

bool canCancel(String createdAt) {
  try {
    String date = createdAt;

    if (RegExp(r'\+\d{2}$').hasMatch(date)) {
      date = "$date:00";
    }

    final created = DateTime.parse(date).toLocal();
    final now = DateTime.now();
    final difference = now.difference(created).inMinutes;

    return difference <= 5;
  } catch (e) {
    print("Erreur date : $e");
    return false;
  }
}
