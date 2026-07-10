import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'driver_service.dart';

class EditVehicleScreen extends StatefulWidget {
  final Map<String, dynamic> currentData;

  const EditVehicleScreen({super.key, required this.currentData});

  @override
  State<EditVehicleScreen> createState() => _EditVehicleScreenState();
}

class _EditVehicleScreenState extends State<EditVehicleScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController marqueCtrl;
  late TextEditingController modeleCtrl;
  late TextEditingController anneeCtrl;
  late TextEditingController immatCtrl;

  final ImagePicker _picker = ImagePicker();

  bool isSubmitting = false;

  // ===================== URL BACKEND =====================
  String? photoPermisRectoUrl;
  String? photoPermisVersoUrl;
  String? carteGriseRectoUrl;
  String? carteGriseVersoUrl;
  String? photoAvantVehiculeUrl;
  String? photoCoteVehiculeUrl;

  // ===================== NEW IMAGES =====================
  XFile? photoPermisRecto;
  Uint8List? photoPermisRectoBytes;

  XFile? photoPermisVerso;
  Uint8List? photoPermisVersoBytes;

  XFile? carteGriseRecto;
  Uint8List? carteGriseRectoBytes;

  XFile? carteGriseVerso;
  Uint8List? carteGriseVersoBytes;

  XFile? photoAvantVehicule;
  Uint8List? photoAvantVehiculeBytes;

  XFile? photoCoteVehicule;
  Uint8List? photoCoteVehiculeBytes;

  @override
  void initState() {
    super.initState();

    marqueCtrl = TextEditingController(
      text: widget.currentData["marque_vehicule"] ?? "",
    );

    modeleCtrl = TextEditingController(
      text: widget.currentData["modele_vehicule"] ?? "",
    );

    anneeCtrl = TextEditingController(
      text: widget.currentData["annee_vehicule"]?.toString() ?? "",
    );

    immatCtrl = TextEditingController(
      text: widget.currentData["immatriculation"] ?? "",
    );

    // ===================== BACKEND IMAGES =====================
    photoPermisRectoUrl = widget.currentData["photo_permis_recto"];
    photoPermisVersoUrl = widget.currentData["photo_permis_verso"];
    carteGriseRectoUrl = widget.currentData["carte_grise_recto"];
    carteGriseVersoUrl = widget.currentData["carte_grise_verso"];
    photoAvantVehiculeUrl = widget.currentData["photo_avant_vehicule"];
    photoCoteVehiculeUrl = widget.currentData["photo_cote_vehicule"];
  }

  // ===================== PICK IMAGE =====================
  Future<void> _pickImage(Function(XFile, Uint8List) onPicked) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (picked != null) {
      final bytes = await picked.readAsBytes();
      onPicked(picked, bytes);
      setState(() {});
    }
  }

  // ===================== SUBMIT =====================
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isSubmitting = true);

    try {
      await DriverService.updateVehicleInfo(
        marqueVehicule: marqueCtrl.text.trim(),
        modeleVehicule: modeleCtrl.text.trim(),
        anneeVehicule: int.parse(anneeCtrl.text.trim()),
        immatriculation: immatCtrl.text.trim(),

        photoPermisRecto: photoPermisRecto,
        photoPermisVerso: photoPermisVerso,
        carteGriseRecto: carteGriseRecto,
        carteGriseVerso: carteGriseVerso,
        photoAvantVehicule: photoAvantVehicule,
        photoCoteVehicule: photoCoteVehicule,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Envoyé pour validation admin"),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Erreur: $e")));
    } finally {
      if (mounted) setState(() => isSubmitting = false);
    }
  }

  // ===================== UI =====================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Modifier véhicule")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _field("Marque", marqueCtrl),
              _field("Modèle", modeleCtrl),
              _field("Année", anneeCtrl, number: true),
              _field("Immatriculation", immatCtrl),

              const SizedBox(height: 20),

              _photo(
                "Permis recto",
                photoPermisRectoBytes,
                photoPermisRectoUrl,
                () {
                  _pickImage((f, b) {
                    photoPermisRecto = f;
                    photoPermisRectoBytes = b;
                  });
                },
              ),

              _photo(
                "Permis verso",
                photoPermisVersoBytes,
                photoPermisVersoUrl,
                () {
                  _pickImage((f, b) {
                    photoPermisVerso = f;
                    photoPermisVersoBytes = b;
                  });
                },
              ),

              _photo(
                "Carte grise recto",
                carteGriseRectoBytes,
                carteGriseRectoUrl,
                () {
                  _pickImage((f, b) {
                    carteGriseRecto = f;
                    carteGriseRectoBytes = b;
                  });
                },
              ),

              _photo(
                "Carte grise verso",
                carteGriseVersoBytes,
                carteGriseVersoUrl,
                () {
                  _pickImage((f, b) {
                    carteGriseVerso = f;
                    carteGriseVersoBytes = b;
                  });
                },
              ),

              _photo(
                "Avant véhicule",
                photoAvantVehiculeBytes,
                photoAvantVehiculeUrl,
                () {
                  _pickImage((f, b) {
                    photoAvantVehicule = f;
                    photoAvantVehiculeBytes = b;
                  });
                },
              ),

              _photo(
                "Côté véhicule",
                photoCoteVehiculeBytes,
                photoCoteVehiculeUrl,
                () {
                  _pickImage((f, b) {
                    photoCoteVehicule = f;
                    photoCoteVehiculeBytes = b;
                  });
                },
              ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSubmitting ? null : _submit,
                  child: isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Envoyer"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ===================== FIELD =====================
  Widget _field(String label, TextEditingController c, {bool number = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        validator: (v) => v == null || v.isEmpty ? "Requis" : null,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  // ===================== PHOTO =====================
  Widget _photo(
    String label,
    Uint8List? bytes,
    String? url,
    VoidCallback onPick,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: _buildImage(bytes, url),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label)),
          TextButton(onPressed: onPick, child: const Text("Choisir")),
        ],
      ),
    );
  }

  // ===================== IMAGE BUILDER =====================
  Widget _buildImage(Uint8List? bytes, String? url) {
    // new image
    if (bytes != null) {
      return Image.memory(bytes, width: 50, height: 50, fit: BoxFit.cover);
    }

    // backend image
    if (url != null && url.isNotEmpty) {
      final fullUrl = url.startsWith("http")
          ? url
          : "http://localhost:3000$url";

      return Image.network(
        fullUrl,
        width: 50,
        height: 50,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 40),
      );
    }

    // fallback
    return Container(
      width: 50,
      height: 50,
      color: Colors.grey.shade200,
      child: const Icon(Icons.image),
    );
  }
}
