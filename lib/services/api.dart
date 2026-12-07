import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:salemina_data/screens/login/login.dart';
import 'package:shared_preferences/shared_preferences.dart';

final navigatorKey = GlobalKey<NavigatorState>();

/// Adds the login token to every request; a 401 sends the user back to login.
class _AuthClient extends http.BaseClient {
  final http.Client _inner = http.Client();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    final response = await _inner.send(request).timeout(const Duration(seconds: 90));
    if (response.statusCode == 401 && token != null) {
      await clearSession();
      navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    }
    return response;
  }
}

final http.Client api = _AuthClient();

Future<void> saveSession(String responseBody) async {
  final data = jsonDecode(responseBody) as Map<String, dynamic>;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('username', data['username'] as String);
  await prefs.setString('token', data['token'] as String);
}

Future<void> clearSession() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('username');
  await prefs.remove('token');
}

String errorMessage(String body, String fallback) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map && decoded['message'] is String) return decoded['message'] as String;
  } catch (_) {}
  return fallback;
}

/// Persian/Arabic keyboards type their own digits.
String toEnglishDigits(String input) => input.replaceAllMapped(
      RegExp('[۰-۹٠-٩]'),
      (m) => (m[0]!.codeUnitAt(0) & 0xF).toString(),
    );
