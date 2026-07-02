import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
// ignore: unused_import
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import '../../config/api_config.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Contrôleurs pour les champs communs
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  // Contrôleurs pour les champs chauffeur (non-photos)
  final dateNaissanceController = TextEditingController();
  final regionController = TextEditingController();
  final gouvernoratController = TextEditingController();
  final delegationController = TextEditingController();
  final marqueVehiculeController = TextEditingController();
  final modeleVehiculeController = TextEditingController();
  final anneeVehiculeController = TextEditingController();
  final immatriculationController = TextEditingController();

  // Variables pour stocker les images (base64)
  String? profilePhotoBase64; // photo de profil
  String? photoPermisRectoBase64;
  String? photoPermisVersoBase64;
  String? carteGriseRectoBase64;
  String? carteGriseVersoBase64;
  String? photoAvantVehiculeBase64;
  String? photoCoteVehiculeBase64;

  // Noms des fichiers sélectionnés (pour affichage)
  String? profilePhotoName;
  String? photoPermisRectoName;
  String? photoPermisVersoName;
  String? carteGriseRectoName;
  String? carteGriseVersoName;
  String? photoAvantVehiculeName;
  String? photoCoteVehiculeName;

  // État du formulaire
  String selectedRole = 'client';
  String selectedSexe = 'homme';
  bool isLoading = false;
  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  final ImagePicker _picker = ImagePicker();

  // Fonction pour sélectionner une image depuis la galerie
  Future<void> _pickImage(String fieldName) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800, // pour réduire la taille
        imageQuality: 80,
      );
      if (image == null) return;

      // Lire le fichier en bytes
      final bytes = await image.readAsBytes();
      final base64String = base64Encode(bytes);

      setState(() {
        switch (fieldName) {
          case 'profile':
            profilePhotoBase64 = base64String;
            profilePhotoName = image.name;
            break;
          case 'permisRecto':
            photoPermisRectoBase64 = base64String;
            photoPermisRectoName = image.name;
            break;
          case 'permisVerso':
            photoPermisVersoBase64 = base64String;
            photoPermisVersoName = image.name;
            break;
          case 'carteGriseRecto':
            carteGriseRectoBase64 = base64String;
            carteGriseRectoName = image.name;
            break;
          case 'carteGriseVerso':
            carteGriseVersoBase64 = base64String;
            carteGriseVersoName = image.name;
            break;
          case 'photoAvant':
            photoAvantVehiculeBase64 = base64String;
            photoAvantVehiculeName = image.name;
            break;
          case 'photoCote':
            photoCoteVehiculeBase64 = base64String;
            photoCoteVehiculeName = image.name;
            break;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erreur lors de la sélection : $e")),
        );
      }
    }
  }

  // Méthode d'inscription
  Future<void> register() async {
    // Validations communes
    if (firstNameController.text.isEmpty ||
        lastNameController.text.isEmpty ||
        phoneController.text.isEmpty ||
        emailController.text.isEmpty ||
        passwordController.text.isEmpty ||
        confirmPasswordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Veuillez remplir tous les champs obligatoires"),
        ),
      );
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Les mots de passe ne correspondent pas")),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      if (selectedRole == 'client') {
        // Inscription client
        final url = Uri.parse("${ApiConfig.baseUrl}/auth/register");
        final response = await http.post(
          url,
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            "firstName": firstNameController.text,
            "lastName": lastNameController.text,
            "phone": phoneController.text,
            "email": emailController.text,
            "password": passwordController.text,
            "confirmPassword": confirmPasswordController.text,
            "sexe": selectedSexe,
            "role": "client",
            "photo": profilePhotoBase64 ?? "", // envoi de la photo en base64
          }),
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Inscription réussie ✅")),
            );
            Navigator.pop(context);
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Erreur : ${response.body}")),
            );
          }
        }
      } else {
        // Inscription chauffeur
        // Vérification des champs obligatoires chauffeur (sauf les photos qui peuvent être optionnelles)
        if (dateNaissanceController.text.isEmpty ||
            regionController.text.isEmpty ||
            gouvernoratController.text.isEmpty ||
            delegationController.text.isEmpty ||
            marqueVehiculeController.text.isEmpty ||
            modeleVehiculeController.text.isEmpty ||
            anneeVehiculeController.text.isEmpty ||
            immatriculationController.text.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Veuillez remplir tous les champs chauffeur"),
            ),
          );
          setState(() => isLoading = false);
          return;
        }

        final url = Uri.parse("${ApiConfig.baseUrl}/auth/register/chauffeur");
        final response = await http.post(
          url,
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            "firstName": firstNameController.text,
            "lastName": lastNameController.text,
            "phone": phoneController.text,
            "email": emailController.text,
            "password": passwordController.text,
            "sexe": selectedSexe,
            "dateNaissance": dateNaissanceController.text,
            "region": regionController.text,
            "gouvernorat": gouvernoratController.text,
            "delegation": delegationController.text,
            "marqueVehicule": marqueVehiculeController.text,
            "modeleVehicule": modeleVehiculeController.text,
            "anneeVehicule": int.tryParse(anneeVehiculeController.text) ?? 0,
            "immatriculation": immatriculationController.text,
            "photoPermisRecto": photoPermisRectoBase64 ?? "",
            "photoPermisVerso": photoPermisVersoBase64 ?? "",
            "carteGriseRecto": carteGriseRectoBase64 ?? "",
            "carteGriseVerso": carteGriseVersoBase64 ?? "",
            "photoAvantVehicule": photoAvantVehiculeBase64 ?? "",
            "photoCoteVehicule": photoCoteVehiculeBase64 ?? "",
          }),
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Inscription chauffeur envoyée ✅")),
            );
            Navigator.pop(context);
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Erreur : ${response.body}")),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible de contacter le serveur")),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    // ... libérer tous les contrôleurs
    firstNameController.dispose();
    lastNameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    dateNaissanceController.dispose();
    regionController.dispose();
    gouvernoratController.dispose();
    delegationController.dispose();
    marqueVehiculeController.dispose();
    modeleVehiculeController.dispose();
    anneeVehiculeController.dispose();
    immatriculationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Inscription",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Sélecteur de rôle
              const Text(
                "Choisissez votre rôle",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildRoleButton("Client", 'client'),
                  const SizedBox(width: 16),
                  _buildRoleButton("Chauffeur", 'chauffeur'),
                ],
              ),
              const SizedBox(height: 24),

              // Champs communs
              _buildTextField(
                controller: firstNameController,
                hint: "Prénom",
                icon: Icons.person_outline,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: lastNameController,
                hint: "Nom",
                icon: Icons.person_outline,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: phoneController,
                hint: "Téléphone",
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: emailController,
                hint: "Adresse email",
                icon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: passwordController,
                hint: "Mot de passe",
                icon: Icons.lock_outline,
                obscure: obscurePassword,
                suffixIcon: IconButton(
                  icon: Icon(
                    obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.grey,
                  ),
                  onPressed: () {
                    setState(() => obscurePassword = !obscurePassword);
                  },
                ),
              ),
              const SizedBox(height: 16),
              _buildTextField(
                controller: confirmPasswordController,
                hint: "Confirmer le mot de passe",
                icon: Icons.lock_outline,
                obscure: obscureConfirmPassword,
                suffixIcon: IconButton(
                  icon: Icon(
                    obscureConfirmPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.grey,
                  ),
                  onPressed: () {
                    setState(
                      () => obscureConfirmPassword = !obscureConfirmPassword,
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Sélecteur de sexe
              const Text(
                "Sexe",
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildSexeButton("Homme", 'homme'),
                  const SizedBox(width: 16),
                  _buildSexeButton("Femme", 'femme'),
                ],
              ),
              const SizedBox(height: 16),

              // Photo de profil (pour tous)
              _buildImagePickerButton(
                label: "Photo de profil",
                fieldName: 'profile',
                base64: profilePhotoBase64,
                fileName: profilePhotoName,
              ),
              const SizedBox(height: 24),

              // Champs spécifiques chauffeur
              if (selectedRole == 'chauffeur') ...[
                const Divider(),
                const Text(
                  "Informations complémentaires (chauffeur)",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: dateNaissanceController,
                  hint: "Date de naissance (AAAA-MM-JJ)",
                  icon: Icons.calendar_today_outlined,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: regionController,
                  hint: "Région",
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: gouvernoratController,
                  hint: "Gouvernorat",
                  icon: Icons.location_city_outlined,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: delegationController,
                  hint: "Délégation",
                  icon: Icons.location_city_outlined,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: marqueVehiculeController,
                  hint: "Marque du véhicule",
                  icon: Icons.directions_car_outlined,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: modeleVehiculeController,
                  hint: "Modèle du véhicule",
                  icon: Icons.directions_car_outlined,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: anneeVehiculeController,
                  hint: "Année du véhicule",
                  icon: Icons.calendar_today_outlined,
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: immatriculationController,
                  hint: "Immatriculation",
                  icon: Icons.confirmation_number_outlined,
                ),
                const SizedBox(height: 16),

                // Toutes les photos chauffeur
                _buildImagePickerButton(
                  label: "Permis recto",
                  fieldName: 'permisRecto',
                  base64: photoPermisRectoBase64,
                  fileName: photoPermisRectoName,
                ),
                const SizedBox(height: 12),
                _buildImagePickerButton(
                  label: "Permis verso",
                  fieldName: 'permisVerso',
                  base64: photoPermisVersoBase64,
                  fileName: photoPermisVersoName,
                ),
                const SizedBox(height: 12),
                _buildImagePickerButton(
                  label: "Carte grise recto",
                  fieldName: 'carteGriseRecto',
                  base64: carteGriseRectoBase64,
                  fileName: carteGriseRectoName,
                ),
                const SizedBox(height: 12),
                _buildImagePickerButton(
                  label: "Carte grise verso",
                  fieldName: 'carteGriseVerso',
                  base64: carteGriseVersoBase64,
                  fileName: carteGriseVersoName,
                ),
                const SizedBox(height: 12),
                _buildImagePickerButton(
                  label: "Photo avant véhicule",
                  fieldName: 'photoAvant',
                  base64: photoAvantVehiculeBase64,
                  fileName: photoAvantVehiculeName,
                ),
                const SizedBox(height: 12),
                _buildImagePickerButton(
                  label: "Photo côté véhicule",
                  fieldName: 'photoCote',
                  base64: photoCoteVehiculeBase64,
                  fileName: photoCoteVehiculeName,
                ),
                const SizedBox(height: 16),
              ],

              // Bouton d'inscription
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: isLoading ? null : register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "S'inscrire",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // Lien vers login
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "Déjà un compte ? ",
                      style: TextStyle(color: Colors.black54, fontSize: 14),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                      },
                      child: const Text(
                        "Connectez-vous",
                        style: TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  // Widget pour bouton de sélection d'image
  Widget _buildImagePickerButton({
    required String label,
    required String fieldName,
    String? base64,
    String? fileName,
  }) {
    return GestureDetector(
      onTap: () => _pickImage(fieldName),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            const Icon(Icons.image_outlined, color: Colors.grey),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                base64 != null
                    ? "✅ $label : ${fileName ?? 'image sélectionnée'}"
                    : "📷 $label (sélectionner)",
                style: TextStyle(
                  color: base64 != null ? Colors.black : Colors.grey.shade600,
                ),
              ),
            ),
            if (base64 != null)
              IconButton(
                icon: const Icon(Icons.clear, size: 18, color: Colors.red),
                onPressed: () {
                  setState(() {
                    switch (fieldName) {
                      case 'profile':
                        profilePhotoBase64 = null;
                        profilePhotoName = null;
                        break;
                      case 'permisRecto':
                        photoPermisRectoBase64 = null;
                        photoPermisRectoName = null;
                        break;
                      case 'permisVerso':
                        photoPermisVersoBase64 = null;
                        photoPermisVersoName = null;
                        break;
                      case 'carteGriseRecto':
                        carteGriseRectoBase64 = null;
                        carteGriseRectoName = null;
                        break;
                      case 'carteGriseVerso':
                        carteGriseVersoBase64 = null;
                        carteGriseVersoName = null;
                        break;
                      case 'photoAvant':
                        photoAvantVehiculeBase64 = null;
                        photoAvantVehiculeName = null;
                        break;
                      case 'photoCote':
                        photoCoteVehiculeBase64 = null;
                        photoCoteVehiculeName = null;
                        break;
                    }
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  // Widgets pour les boutons de rôle et sexe (inchangés)
  Widget _buildRoleButton(String label, String role) {
    final isSelected = selectedRole == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedRole = role),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.amber : Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? Colors.amber : Colors.transparent,
              width: 2,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.black : Colors.black54,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSexeButton(String label, String sexe) {
    final isSelected = selectedSexe == sexe;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedSexe = sexe),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.amber : Colors.grey[200],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? Colors.amber : Colors.transparent,
              width: 2,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.black : Colors.black54,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: Colors.grey),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: const Color(0xFFF5F5F5),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.amber, width: 1.5),
        ),
      ),
    );
  }
}
