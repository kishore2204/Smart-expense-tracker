import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = "http://192.168.2.108:8000";

  static Future<Map<String,dynamic>> parseSMS({
    required String body,
    required String timestamp,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/parse_sms"),
      headers: {
        "Content-type" : "application/json",
      },
      body: jsonEncode({
        "body" : body,
        "timestamp" : timestamp,
      })
    );

    return jsonDecode(response.body);
  }
}