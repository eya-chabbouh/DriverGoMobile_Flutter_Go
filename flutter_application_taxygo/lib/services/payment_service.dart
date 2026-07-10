import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../config/api_config.dart';

class PaymentService {
  static Future<void> pay({required int rideId, required double amount}) async {
    final response = await http.post(
      Uri.parse("${ApiConfig.baseUrl}/payment/create-intent"),

      headers: {"Content-Type": "application/json"},

      body: jsonEncode({"ride_id": rideId, "amount": amount}),
    );

    if (response.statusCode != 200) {
      throw Exception("Erreur création paiement");
    }

    final data = jsonDecode(response.body);

    String clientSecret = data["client_secret"];

    // ========================
    // MOBILE
    // ========================

    if (!kIsWeb) {
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,

          merchantDisplayName: "TaxiGo",
        ),
      );

      await Stripe.instance.presentPaymentSheet();
    }
    // ========================
    // WEB
    // ========================
    else {
      final url = data["checkout_url"];

      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    }
  }
}
