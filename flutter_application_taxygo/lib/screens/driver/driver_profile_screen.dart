import 'package:flutter/material.dart';
import 'driver_service.dart';
import 'edit_personal_screen.dart';
import 'edit_vehicle_screen.dart';
import 'edit_account_screen.dart'; // à ajouter en haut

class DriverProfileScreen extends StatefulWidget {
  const DriverProfileScreen({super.key});

  @override
  State<DriverProfileScreen> createState() => _DriverProfileScreenState();
}

class _DriverProfileScreenState extends State<DriverProfileScreen> {
  Map<String, dynamic>? profile;
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      isLoading = true;
      error = null;
    });
    try {
      final data = await DriverService.getVehicleProfile();
      setState(() {
        profile = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        error = "Impossible de charger le profil";
        isLoading = false;
      });
    }
  }

  void _goToEditAccount() async {
    final user = profile?["user"] ?? {};
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditAccountScreen(currentUser: user)),
    );
    if (updated == true) _loadProfile();
  }

  void _goToEditPersonal() async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditPersonalScreen(currentData: profile!),
      ),
    );
    if (updated == true) _loadProfile();
  }

  void _goToEditVehicle() async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditVehicleScreen(currentData: profile!),
      ),
    );
    if (updated == true) _loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        title: const Text(
          "Mon profil",
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error!),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _loadProfile,
                    child: const Text("Réessayer"),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadProfile,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatusBanner(),
                    const SizedBox(height: 20),

                    // ===== SECTION INFOS PERSONNELLES =====
                    _sectionHeader(
                      "Informations personnelles",
                      _goToEditPersonal,
                    ),
                    _infoTile("Date de naissance", profile?["date_naissance"]),
                    _infoTile("Région", profile?["region"]),
                    _infoTile("Gouvernorat", profile?["gouvernorat"]),
                    _infoTile("Délégation", profile?["delegation"]),

                    const SizedBox(height: 24),

                    // ===== SECTION VEHICULE =====
                    _sectionHeader("Véhicule", _goToEditVehicle),
                    _infoTile("Marque", profile?["marque_vehicule"]),
                    _infoTile("Modèle", profile?["modele_vehicule"]),
                    _infoTile("Année", profile?["annee_vehicule"]),
                    _infoTile("Immatriculation", profile?["immatriculation"]),

                    // ===== SECTION COMPTE =====
                    _sectionHeader("Mon compte", _goToEditAccount),
                    _infoTile("Prénom", profile?["user"]?["first_name"]),
                    _infoTile("Nom", profile?["user"]?["last_name"]),
                    _infoTile("Téléphone", profile?["user"]?["phone"]),
                    _infoTile("Email", profile?["user"]?["email"]),
                    _infoTile("Sexe", profile?["user"]?["sexe"]),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatusBanner() {
    final status = profile?["validation_status"] ?? "approved";
    final isPending = status == "pending";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isPending ? Colors.orange.shade50 : Colors.green.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isPending ? Colors.orange.shade200 : Colors.green.shade200,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isPending
                ? Icons.hourglass_top_rounded
                : Icons.check_circle_rounded,
            color: isPending ? Colors.orange : Colors.green,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isPending
                  ? "Votre modification du véhicule est en attente de validation"
                  : "Votre profil véhicule est validé",
              style: TextStyle(
                color: isPending
                    ? Colors.orange.shade800
                    : Colors.green.shade800,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, VoidCallback onEdit) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade800,
            ),
          ),
          TextButton.icon(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_rounded, size: 16),
            label: const Text("Modifier"),
            style: TextButton.styleFrom(foregroundColor: Colors.green),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(String label, dynamic value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          Flexible(
            child: Text(
              "${value ?? '-'}",
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
