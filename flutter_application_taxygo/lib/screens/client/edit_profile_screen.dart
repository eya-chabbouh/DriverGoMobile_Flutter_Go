import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/api_config.dart';
import 'client_service.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> currentUser;

  const EditProfileScreen({super.key, required this.currentUser});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController firstNameController;

  late TextEditingController lastNameController;

  late TextEditingController phoneController;

  late TextEditingController emailController;

  String sexe = "homme";

  XFile? image;

  Uint8List? imageBytes;

  String? oldPhoto;

  bool loading = false;

  @override
  void initState() {
    super.initState();

    firstNameController = TextEditingController(
      text: widget.currentUser["first_name"] ?? "",
    );

    lastNameController = TextEditingController(
      text: widget.currentUser["last_name"] ?? "",
    );

    phoneController = TextEditingController(
      text: widget.currentUser["phone"] ?? "",
    );

    emailController = TextEditingController(
      text: widget.currentUser["email"] ?? "",
    );

    sexe = widget.currentUser["sexe"] ?? "homme";

    oldPhoto = widget.currentUser["photo"];
  }

  // ============================
  // CHOISIR IMAGE
  // ============================

  Future<void> pickImage() async {
    final picker = ImagePicker();

    final result = await picker.pickImage(
      source: ImageSource.gallery,

      imageQuality: 80,
    );

    if (result != null) {
      final bytes = await result.readAsBytes();

      setState(() {
        image = result;

        imageBytes = bytes;
      });
    }
  }

  // ============================
  // SAVE
  // ============================

  Future<void> save() async {
    setState(() {
      loading = true;
    });

    try {
      final success = await ClientService.updateProfile(
        firstName: firstNameController.text,

        lastName: lastNameController.text,

        phone: phoneController.text,

        email: emailController.text,

        sexe: sexe,

        photo: image,
      );

      if (success) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Erreur modification profil")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }

    setState(() {
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Modifier profil")),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          children: [
            // ============================
            // PHOTO PROFILE
            // ============================
            GestureDetector(
              onTap: pickImage,

              child: CircleAvatar(
                radius: 55,

                backgroundImage: imageBytes != null
                    ? MemoryImage(imageBytes!)
                    : (oldPhoto != null && oldPhoto!.isNotEmpty)
                    ? NetworkImage("${ApiConfig.baseUrl}$oldPhoto")
                    : null,

                child:
                    imageBytes == null &&
                        (oldPhoto == null || oldPhoto!.isEmpty)
                    ? const Icon(Icons.camera_alt, size: 40)
                    : null,
              ),
            ),

            const SizedBox(height: 25),

            TextField(
              controller: firstNameController,

              decoration: const InputDecoration(labelText: "Prénom"),
            ),

            TextField(
              controller: lastNameController,

              decoration: const InputDecoration(labelText: "Nom"),
            ),

            TextField(
              controller: phoneController,

              keyboardType: TextInputType.phone,

              decoration: const InputDecoration(labelText: "Téléphone"),
            ),

            TextField(
              controller: emailController,

              decoration: const InputDecoration(labelText: "Email"),
            ),

            DropdownButtonFormField<String>(
              value: sexe,

              items: const [
                DropdownMenuItem(value: "homme", child: Text("Homme")),

                DropdownMenuItem(value: "femme", child: Text("Femme")),
              ],

              onChanged: (value) {
                setState(() {
                  sexe = value!;
                });
              },

              decoration: const InputDecoration(labelText: "Sexe"),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,

              height: 50,

              child: ElevatedButton(
                onPressed: loading ? null : save,

                child: loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Enregistrer"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    firstNameController.dispose();

    lastNameController.dispose();

    phoneController.dispose();

    emailController.dispose();

    super.dispose();
  }
}
