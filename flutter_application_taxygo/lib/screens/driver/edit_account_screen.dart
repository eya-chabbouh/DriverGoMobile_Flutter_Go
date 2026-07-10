import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'driver_service.dart';
import 'change_password_screen.dart';

class EditAccountScreen extends StatefulWidget {
  final Map<String, dynamic> currentUser; // profile["user"]
  const EditAccountScreen({super.key, required this.currentUser});

  @override
  State<EditAccountScreen> createState() => _EditAccountScreenState();
}

class _EditAccountScreenState extends State<EditAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController firstNameCtrl;
  late TextEditingController lastNameCtrl;
  late TextEditingController phoneCtrl;
  late TextEditingController emailCtrl;
  String? sexe;
  XFile? pickedPhoto;
  Uint8List? pickedBytes; // aperçu compatible web + mobile
  bool isSubmitting = false;

  @override
  void initState() {
    super.initState();
    firstNameCtrl = TextEditingController(
      text: "${widget.currentUser["first_name"] ?? ""}",
    );
    lastNameCtrl = TextEditingController(
      text: "${widget.currentUser["last_name"] ?? ""}",
    );
    phoneCtrl = TextEditingController(
      text: "${widget.currentUser["phone"] ?? ""}",
    );
    emailCtrl = TextEditingController(
      text: "${widget.currentUser["email"] ?? ""}",
    );
    sexe = widget.currentUser["sexe"];
  }

  @override
  void dispose() {
    firstNameCtrl.dispose();
    lastNameCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      final bytes = await file.readAsBytes();
      setState(() {
        pickedPhoto = file;
        pickedBytes = bytes;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSubmitting = true);

    try {
      await DriverService.updateUserInfo(
        firstName: firstNameCtrl.text.trim(),
        lastName: lastNameCtrl.text.trim(),
        phone: phoneCtrl.text.trim(),
        email: emailCtrl.text.trim(),
        sexe: sexe,
        photo: pickedPhoto,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Compte mis à jour"),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur: $e"), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentPhotoUrl = widget.currentUser["photo"];

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        title: const Text(
          "Mon compte",
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _pickPhoto,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor: Colors.grey.shade200,
                          backgroundImage: pickedBytes != null
                              ? MemoryImage(pickedBytes!) as ImageProvider
                              : (currentPhotoUrl != null &&
                                        currentPhotoUrl.toString().isNotEmpty
                                    ? NetworkImage(
                                            DriverService.resolvePhotoUrl(
                                              currentPhotoUrl,
                                            ),
                                          )
                                          as ImageProvider
                                    : null),
                          child:
                              (pickedBytes == null &&
                                  (currentPhotoUrl == null ||
                                      currentPhotoUrl.toString().isEmpty))
                              ? const Icon(Icons.person, size: 40)
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _buildField("Prénom", firstNameCtrl),
                _buildField("Nom", lastNameCtrl),
                _buildField(
                  "Téléphone",
                  phoneCtrl,
                  keyboardType: TextInputType.phone,
                ),
                _buildField(
                  "Email",
                  emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: sexe,
                  decoration: InputDecoration(
                    labelText: "Sexe",
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.shade200),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: "homme", child: Text("Homme")),
                    DropdownMenuItem(value: "femme", child: Text("Femme")),
                  ],
                  onChanged: (v) => setState(() => sexe = v),
                  validator: (v) => v == null ? "Champ requis" : null,
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ChangePasswordScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.lock_outline, color: Colors.green),
                  label: const Text(
                    "Changer le mot de passe",
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text("Enregistrer"),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController ctrl, {
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
        ),
        validator: (v) =>
            (v == null || v.trim().isEmpty) ? "Champ requis" : null,
      ),
    );
  }
}
