import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/api_config.dart';

class DriverService {
  // ================= TOKEN =================
  static Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token") ?? "";

    return {"Authorization": "Bearer $token"};
  }

  // ================= USER ID =================
  static Future<int> _getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt("user_id") ?? 0;
  }

  // ================= GET PROFILE =================
  static Future<Map<String, dynamic>> getVehicleProfile() async {
    final id = await _getUserId();
    final headers = await _headers();

    final res = await http.get(
      Uri.parse("${ApiConfig.baseUrl}/driver/$id/profile"),
      headers: headers..addAll({"Content-Type": "application/json"}),
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      throw Exception("Erreur ${res.statusCode} profil");
    }
  }

  // ================= UPDATE USER ACCOUNT (multipart) =================
  static Future<Map<String, dynamic>> updateUserInfo({
    String? firstName,
    String? lastName,
    String? phone,
    String? email,
    String? sexe, // "homme" ou "femme"
    XFile? photo,
  }) async {
    final id = await _getUserId();
    final headers = await _headers();

    final uri = Uri.parse("${ApiConfig.baseUrl}/driver/$id/account");
    final request = http.MultipartRequest("PATCH", uri);

    request.headers.addAll(headers);

    // ================= TEXT FIELDS =================
    if (firstName != null) request.fields["first_name"] = firstName;
    if (lastName != null) request.fields["last_name"] = lastName;
    if (phone != null) request.fields["phone"] = phone;
    if (email != null) request.fields["email"] = email;
    if (sexe != null) request.fields["sexe"] = sexe;

    // ================= FILE =================
    await _addFile(request, "photo", photo);

    // ================= SEND =================
    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      throw Exception("Erreur ${res.statusCode}: ${res.body}");
    }
  }

  // ================= UPDATE PERSONAL INFO =================
  static Future<Map<String, dynamic>> updatePersonalInfo({
    required String dateNaissance,
    required String region,
    required String gouvernorat,
    required String delegation,
  }) async {
    final id = await _getUserId();
    final headers = await _headers();

    final body = jsonEncode({
      "date_naissance": dateNaissance,
      "region": region,
      "gouvernorat": gouvernorat,
      "delegation": delegation,
    });

    final res = await http.patch(
      Uri.parse("${ApiConfig.baseUrl}/driver/$id/personal"),
      headers: headers..addAll({"Content-Type": "application/json"}),
      body: body,
    );

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      throw Exception("Erreur ${res.statusCode} personal update");
    }
  }

  // ================= UPLOAD FILE HELPER (WEB + MOBILE) =================
  static Future<void> _addFile(
    http.MultipartRequest request,
    String field,
    XFile? file,
  ) async {
    if (file == null) return;

    final bytes = await file.readAsBytes();

    request.files.add(
      http.MultipartFile.fromBytes(field, bytes, filename: file.name),
    );
  }

  // ================= UPDATE VEHICLE (FULL FIX WEB + MOBILE) =================
  static Future<Map<String, dynamic>> updateVehicleInfo({
    required String marqueVehicule,
    required String modeleVehicule,
    required int anneeVehicule,
    required String immatriculation,

    XFile? photoPermisRecto,
    XFile? photoPermisVerso,
    XFile? carteGriseRecto,
    XFile? carteGriseVerso,
    XFile? photoAvantVehicule,
    XFile? photoCoteVehicule,
  }) async {
    final id = await _getUserId();
    final headers = await _headers();

    final uri = Uri.parse("${ApiConfig.baseUrl}/driver/$id/vehicule");
    final request = http.MultipartRequest("PATCH", uri);

    request.headers.addAll(headers);

    // ================= TEXT FIELDS =================
    request.fields["marque_vehicule"] = marqueVehicule;
    request.fields["modele_vehicule"] = modeleVehicule;
    request.fields["annee_vehicule"] = anneeVehicule.toString();
    request.fields["immatriculation"] = immatriculation;

    // ================= FILES =================
    await _addFile(request, "photo_permis_recto", photoPermisRecto);
    await _addFile(request, "photo_permis_verso", photoPermisVerso);
    await _addFile(request, "carte_grise_recto", carteGriseRecto);
    await _addFile(request, "carte_grise_verso", carteGriseVerso);
    await _addFile(request, "photo_avant_vehicule", photoAvantVehicule);
    await _addFile(request, "photo_cote_vehicule", photoCoteVehicule);

    // ================= SEND =================
    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      throw Exception("Erreur ${res.statusCode}: ${res.body}");
    }
  }

  // ================= RESOLVE PHOTO URL =================
  // Transforme un chemin relatif "/storage/..." renvoyé par le backend
  // en URL absolue utilisable par NetworkImage.
  static String resolvePhotoUrl(String? path) {
    if (path == null || path.isEmpty) return "";
    if (path.startsWith("http")) return path; // déjà une URL complète

    // Si ApiConfig.baseUrl = "http://192.168.1.10:3000/api"
    // on enlève le "/api" final pour retomber sur la racine du serveur
    final base = ApiConfig.baseUrl.replaceAll(RegExp(r"/api/?$"), "");
    return "$base$path";
  }

  // ================= UPDATE PASSWORD =================
  static Future<String> updatePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final id = await _getUserId();
    final headers = await _headers();

    final res = await http.patch(
      Uri.parse("${ApiConfig.baseUrl}/driver/$id/password"),
      headers: headers..addAll({"Content-Type": "application/json"}),
      body: jsonEncode({
        "old_password": oldPassword,
        "new_password": newPassword,
      }),
    );

    final decoded = jsonDecode(res.body);

    if (res.statusCode == 200) {
      return decoded["message"] ?? "Mot de passe mis à jour";
    } else {
      throw Exception(decoded["error"] ?? "Erreur ${res.statusCode}");
    }
  }
}
