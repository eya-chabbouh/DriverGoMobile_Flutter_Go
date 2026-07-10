import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import 'client_service.dart';
import 'edit_profile_screen.dart';
import 'change_password_screen.dart';

class ClientProfileScreen extends StatefulWidget {
  const ClientProfileScreen({super.key});

  @override
  State<ClientProfileScreen> createState() => _ClientProfileScreenState();
}

class _ClientProfileScreenState extends State<ClientProfileScreen> {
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
      final data = await ClientService.getProfile();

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

  void _editProfile() async {
    final updated = await Navigator.push(
      context,

      MaterialPageRoute(
        builder: (_) => EditProfileScreen(currentUser: profile!),
      ),
    );

    if (updated == true) {
      _loadProfile();
    }
  }

  void _changePassword() {
    Navigator.push(
      context,

      MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
    );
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
                  crossAxisAlignment: CrossAxisAlignment.center,

                  children: [
                    // ======================
                    // PHOTO PROFIL
                    // ======================
                    CircleAvatar(
                      radius: 55,

                      backgroundImage:
                          profile?["photo"] != null &&
                              profile!["photo"].toString().isNotEmpty
                          ? NetworkImage(
                              "${ApiConfig.baseUrl}${profile!["photo"]}",
                            )
                          : null,

                      child: profile?["photo"] == null
                          ? const Icon(Icons.person, size: 55)
                          : null,
                    ),

                    const SizedBox(height: 25),

                    _sectionHeader("Informations personnelles", _editProfile),

                    _infoTile("Prénom", profile?["first_name"]),

                    _infoTile("Nom", profile?["last_name"]),

                    _infoTile("Téléphone", profile?["phone"]),

                    _infoTile("Email", profile?["email"]),

                    _infoTile("Sexe", profile?["sexe"]),

                    const SizedBox(height: 25),

                    _sectionHeader("Sécurité", _changePassword),

                    _infoTile("Mot de passe", "********"),
                  ],
                ),
              ),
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

            icon: const Icon(Icons.edit, size: 16),

            label: const Text("Modifier"),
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

              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
