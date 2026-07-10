import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../config/api_config.dart';

class ReservationScreen extends StatefulWidget {
  final int clientId;

  const ReservationScreen({super.key, required this.clientId});

  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  final pickupController = TextEditingController();

  final destinationController = TextEditingController();

  final distanceController = TextEditingController();
  final durationController = TextEditingController();
  List tariffs = [];

  String? category;

  String period = "day";

  double? selectedBasePrice;

  double? price;

  bool loading = false;

  @override
  void initState() {
    super.initState();

    getTarifs();
  }

  // =====================================
  // GET TARIFS ADMIN
  // =====================================

  Future<void> getTarifs() async {
    try {
      print("API : ${ApiConfig.baseUrl}");

      final response = await http.get(
        Uri.parse("${ApiConfig.baseUrl}/tarifs/client"),
      );

      print(response.body);

      if (response.statusCode == 200) {
        setState(() {
          tariffs = jsonDecode(response.body);

          if (tariffs.isNotEmpty) {
            category = tariffs[0]["vehicle_category"];

            selectedBasePrice = tariffs[0]["base_price"].toDouble();
          }
        });
      }
    } catch (e) {
      print("Erreur tarif : $e");
    }
  }

  // =====================================
  // CREATE RIDE
  // =====================================

  Future<void> createRide() async {
    if (category == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Choisir une catégorie")));

      return;
    }

    if (distanceController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Entrer la distance")));

      return;
    }
    if (durationController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Entrer la durée")));

      return;
    }

    setState(() {
      loading = true;
    });

    try {
      final response = await http.post(
        Uri.parse("${ApiConfig.baseUrl}/rides"),

        headers: {"Content-Type": "application/json"},

        body: jsonEncode({
          "client_id": widget.clientId,

          "pickup": pickupController.text,

          "destination": destinationController.text,

          "distance": double.parse(distanceController.text),
          // durée test manuelle
          "duration": double.parse(durationController.text),

          "category": category,

          // AJOUT PERIODE
          "period": period,
        }),
      );

      print(response.body);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          price = data["ride"]["price"].toDouble();
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Course créée avec succès")),
        );
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(response.body)));
      }
    } catch (e) {
      print(e);
    } finally {
      setState(() {
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Réserver une course")),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            TextField(
              controller: pickupController,

              decoration: const InputDecoration(
                labelText: "Départ",

                prefixIcon: Icon(Icons.location_on),
              ),
            ),

            const SizedBox(height: 15),

            TextField(
              controller: destinationController,

              decoration: const InputDecoration(
                labelText: "Destination",

                prefixIcon: Icon(Icons.flag),
              ),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: durationController,

              keyboardType: TextInputType.number,

              decoration: const InputDecoration(
                labelText: "Durée (minutes) test",

                prefixIcon: Icon(Icons.timer),
              ),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: distanceController,

              keyboardType: TextInputType.number,

              decoration: const InputDecoration(
                labelText: "Distance (km) test",

                prefixIcon: Icon(Icons.route),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              "Choisir catégorie",

              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            DropdownButtonFormField<String>(
              value: category,

              decoration: const InputDecoration(border: OutlineInputBorder()),

              items: tariffs.map<DropdownMenuItem<String>>((tarif) {
                return DropdownMenuItem(
                  value: tarif["vehicle_category"],

                  child: Text(
                    "${tarif["vehicle_category"]} - Prix base : ${tarif["base_price"]} DT",
                  ),
                );
              }).toList(),

              onChanged: (value) {
                setState(() {
                  category = value;

                  final selected = tariffs.firstWhere(
                    (t) => t["vehicle_category"] == value,
                  );

                  selectedBasePrice = selected["base_price"].toDouble();
                });
              },
            ),

            const SizedBox(height: 15),

            if (selectedBasePrice != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(15),

                  child: Text(
                    "Prix de base : $selectedBasePrice DT",

                    style: const TextStyle(
                      fontSize: 18,

                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 25),

            const Text(
              "Choisir période tarifaire",

              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            DropdownButtonFormField<String>(
              value: period,

              decoration: const InputDecoration(border: OutlineInputBorder()),

              items: const [
                DropdownMenuItem(value: "day", child: Text("Jour normal ×1")),

                DropdownMenuItem(value: "night", child: Text("Nuit ×1.30")),

                DropdownMenuItem(
                  value: "peak",

                  child: Text("Heure de pointe ×1.20"),
                ),

                DropdownMenuItem(
                  value: "weekend",

                  child: Text("Weekend ×1.25"),
                ),
              ],

              onChanged: (value) {
                setState(() {
                  period = value!;
                });
              },
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,

              child: ElevatedButton(
                onPressed: loading ? null : createRide,

                child: loading
                    ? const CircularProgressIndicator()
                    : const Text("Confirmer la course"),
              ),
            ),

            const SizedBox(height: 30),

            if (price != null)
              Center(
                child: Text(
                  "Prix total estimé : ${price!.toStringAsFixed(2)} DT",

                  style: const TextStyle(
                    fontSize: 22,

                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
