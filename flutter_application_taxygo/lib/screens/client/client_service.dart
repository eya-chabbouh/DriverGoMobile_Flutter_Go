import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';

class ClientService {
  // ============================
  // GET PROFILE
  // GET /client/:id/profile
  // ============================
  static Future<Map<String, dynamic>> getProfile() async {
    final prefs = await SharedPreferences.getInstance();

    final id = prefs.getInt("user_id");

    if (id == null) {
      throw Exception("user_id introuvable");
    }

    final response = await http.get(
      Uri.parse("${ApiConfig.baseUrl}/client/$id/profile"),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(response.body);
  }

  // ============================
  // UPDATE PROFILE
  // PATCH /client/:id/profile
  // multipart/form-data
  // ============================
  static Future<bool> updateProfile({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required String sexe,
    XFile? photo,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final id = prefs.getInt("user_id");

    if (id == null) {
      throw Exception("user_id introuvable");
    }

    var request = http.MultipartRequest(
      "PATCH",

      Uri.parse("${ApiConfig.baseUrl}/client/$id/profile"),
    );

    request.fields.addAll({
      "first_name": firstName,

      "last_name": lastName,

      "phone": phone,

      "email": email,

      "sexe": sexe,
    });

    // upload photo compatible Web + Android

    if (photo != null) {
      final bytes = await photo.readAsBytes();

      request.files.add(
        http.MultipartFile.fromBytes("photo", bytes, filename: photo.name),
      );
    }

    final response = await request.send();

    if (response.statusCode == 200) {
      return true;
    }

    return false;
  }

  // ============================
  // CHANGE PASSWORD
  // PATCH /client/:id/password
  // ============================
  static Future<bool> changePassword(
    String oldPassword,

    String newPassword,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final id = prefs.getInt("user_id");

    final response = await http.patch(
      Uri.parse("${ApiConfig.baseUrl}/client/$id/password"),

      headers: {"Content-Type": "application/json"},

      body: jsonEncode({
        "old_password": oldPassword,

        "new_password": newPassword,
      }),
    );

    return response.statusCode == 200;
  }
}
