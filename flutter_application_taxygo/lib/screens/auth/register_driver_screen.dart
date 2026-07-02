import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../config/api_config.dart';

class RegisterDriverScreen extends StatefulWidget {
  const RegisterDriverScreen({super.key});

  @override
  State<RegisterDriverScreen> createState() => _RegisterDriverScreenState();
}

class _RegisterDriverScreenState extends State<RegisterDriverScreen> {
  int step = 0;
  bool isLoading = false;

  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  final delegation = TextEditingController();
  final modele = TextEditingController();
  final immatriculation = TextEditingController();
  final annee = TextEditingController();

  String sexe = "homme";
  DateTime? selectedDate;

  String? selectedRegion;
  String? selectedGouv;
  String? selectedCar;

  final regions = ["Nord", "Centre", "Sud"];
  final gouvernorats = ["Tunis", "Nabeul", "Sousse"];
  final cars = ["Toyota", "Kia", "Hyundai"];

  final picker = ImagePicker();

  // IMAGES
  XFile? photo;
  XFile? permisRecto;
  XFile? permisVerso;
  XFile? carteGriseRecto;
  XFile? carteGriseVerso;
  XFile? photoAvant;
  XFile? photoCote;

  // PICK IMAGE
  Future<void> pickImage(Function(XFile) setFile) async {
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) {
      setState(() => setFile(img));
    }
  }

  // DATE
  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      initialDate: DateTime(2000),
    );
    if (date != null) {
      setState(() => selectedDate = date);
    }
  }

  // VALIDATION SIMPLE
  bool validate() {
    if (firstName.text.isEmpty ||
        lastName.text.isEmpty ||
        phone.text.isEmpty ||
        email.text.isEmpty ||
        password.text.isEmpty ||
        confirmPassword.text.isEmpty ||
        selectedDate == null) {
      return false;
    }
    return password.text == confirmPassword.text;
  }

  // UPLOAD MULTI-PLATFORM (WEB + MOBILE)
  late http.MultipartRequest request;

  Future<void> addFile(String key, XFile? file) async {
    if (file == null) return;

    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes(key, bytes, filename: file.name),
      );
    } else {
      request.files.add(await http.MultipartFile.fromPath(key, file.path));
    }
  }

  // REGISTER DRIVER
  Future<void> registerDriver() async {
    setState(() => isLoading = true);

    try {
      request = http.MultipartRequest(
        "POST",
        Uri.parse("${ApiConfig.baseUrl}/auth/register/chauffeur"),
      );

      // TEXT
      request.fields['first_name'] = firstName.text;
      request.fields['last_name'] = lastName.text;
      request.fields['phone'] = phone.text;
      request.fields['email'] = email.text;
      request.fields['password'] = password.text;
      request.fields['confirm_password'] = confirmPassword.text;
      request.fields['sexe'] = sexe;
      request.fields['date_naissance'] = DateFormat(
        'yyyy-MM-dd',
      ).format(selectedDate!);
      request.fields['region'] = selectedRegion ?? "";
      request.fields['gouvernorat'] = selectedGouv ?? "";
      request.fields['delegation'] = delegation.text;
      request.fields['marque_vehicule'] = selectedCar ?? "";
      request.fields['modele_vehicule'] = modele.text;
      request.fields['annee_vehicule'] = annee.text;
      request.fields['immatriculation'] = immatriculation.text;

      // FILES
      await addFile("photo", photo);
      await addFile("photo_permis_recto", permisRecto);
      await addFile("photo_permis_verso", permisVerso);
      await addFile("carte_grise_recto", carteGriseRecto);
      await addFile("carte_grise_verso", carteGriseVerso);
      await addFile("photo_avant_vehicule", photoAvant);
      await addFile("photo_cote_vehicule", photoCote);

      var response = await request.send();

      setState(() => isLoading = false);

      if (!mounted) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Inscription réussie 🚕")));
        Navigator.pop(context);
      } else {
        final res = await response.stream.bytesToString();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(res)));
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Erreur: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: const Text(
          "Inscription Chauffeur",
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black),
        ),
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        centerTitle: true,
      ),
      body: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(
            context,
          ).colorScheme.copyWith(primary: Colors.green),
        ),
        child: Stepper(
          type: StepperType.horizontal,
          currentStep: step,

          onStepContinue: () {
            if (step == 0 && !validate()) return;

            if (step < 3) {
              setState(() => step++);
            } else {
              registerDriver();
            }
          },

          onStepCancel: () {
            if (step > 0) setState(() => step--);
          },

          controlsBuilder: (context, details) {
            return Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : details.onStepContinue,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: isLoading && step == 3
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                step == 3 ? "Envoyer" : "Suivant",
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ),
                  if (step > 0) ...[
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 48,
                      child: TextButton(
                        onPressed: details.onStepCancel,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                        ),
                        child: const Text("Retour"),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },

          steps: [
            Step(
              title: const Text("Compte"),
              isActive: step >= 0,
              content: Column(
                children: [
                  text(firstName, "Prénom"),
                  text(lastName, "Nom"),
                  text(phone, "Téléphone"),
                  text(email, "Email"),
                  text(password, "Mot de passe", obscure: true),
                  text(confirmPassword, "Confirmer", obscure: true),
                  _dateTile(),
                ],
              ),
            ),

            Step(
              title: const Text("Lieu"),
              isActive: step >= 1,
              content: Column(
                children: [
                  dropdown(
                    "Région",
                    regions,
                    selectedRegion,
                    (v) => setState(() => selectedRegion = v),
                  ),
                  dropdown(
                    "Gouvernorat",
                    gouvernorats,
                    selectedGouv,
                    (v) => setState(() => selectedGouv = v),
                  ),
                  text(delegation, "Délégation"),
                ],
              ),
            ),

            Step(
              title: const Text("Voiture"),
              isActive: step >= 2,
              content: Column(
                children: [
                  dropdown(
                    "Marque",
                    cars,
                    selectedCar,
                    (v) => setState(() => selectedCar = v),
                  ),
                  text(modele, "Modèle"),
                  text(annee, "Année"),
                  text(immatriculation, "Immatriculation"),
                ],
              ),
            ),

            Step(
              title: const Text("Docs"),
              isActive: step >= 3,
              content: Column(
                children: [
                  imageBtn("Photo profil", photo, (x) => photo = x),
                  imageBtn("Permis recto", permisRecto, (x) => permisRecto = x),
                  imageBtn("Permis verso", permisVerso, (x) => permisVerso = x),
                  imageBtn(
                    "Carte grise recto",
                    carteGriseRecto,
                    (x) => carteGriseRecto = x,
                  ),
                  imageBtn(
                    "Carte grise verso",
                    carteGriseVerso,
                    (x) => carteGriseVerso = x,
                  ),
                  imageBtn("Avant véhicule", photoAvant, (x) => photoAvant = x),
                  imageBtn("Côté véhicule", photoCote, (x) => photoCote = x),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget text(TextEditingController c, String label, {bool obscure = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          obscureText: obscure,
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade200),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.green, width: 1.6),
            ),
          ),
        ),
      );

  Widget _dateTile() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: const Icon(Icons.calendar_today_rounded, color: Colors.green),
        title: Text(
          selectedDate == null
              ? "Date de naissance"
              : DateFormat('yyyy-MM-dd').format(selectedDate!),
          style: TextStyle(
            color: selectedDate == null ? Colors.grey.shade600 : Colors.black,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: pickDate,
      ),
    );
  }

  Widget dropdown(
    String label,
    List<String> items,
    String? value,
    Function(String?) onChanged,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: DropdownButtonFormField(
      value: value,
      items: items
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.green, width: 1.6),
        ),
      ),
    ),
  );

  Widget imageBtn(String label, XFile? file, Function(XFile) onPick) {
    final bool done = file != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => pickImage(onPick),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: done ? Colors.green : Colors.grey.shade200,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  done ? Icons.check_circle_rounded : Icons.image_outlined,
                  color: done ? Colors.green : Colors.grey.shade500,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: done ? Colors.black : Colors.grey.shade700,
                      fontWeight: done ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ),
                Text(
                  done ? "Ajouté" : "Choisir",
                  style: TextStyle(
                    color: done ? Colors.green : Colors.grey.shade500,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
