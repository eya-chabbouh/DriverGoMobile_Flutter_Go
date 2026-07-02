import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  static String get baseUrl {
    // 🌐 Flutter Web (Chrome)
    if (kIsWeb) {
      return "http://127.0.0.1:3000";
    }

    // 📱 Android Emulator
    if (Platform.isAndroid) {
      return "http://10.0.2.2:3000";
    }

    // 🍎 iOS Simulator
    if (Platform.isIOS) {
      return "http://127.0.0.1:3000";
    }

    // 📱 Device réel (Wi-Fi local)
    return "http://192.168.1.25:3000"; // 🔴 change IP ici
  }
}
