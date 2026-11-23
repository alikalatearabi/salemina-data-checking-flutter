import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:salemina_data/widgets/custom_snack_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:salemina_data/constants.dart';

Future<String?> loginService(
  BuildContext context,
  TextEditingController nameController,
  TextEditingController passwordController,
) async {
  final username = nameController.text.trim();
  final password = passwordController.text.trim();

  final url = Uri.parse('$baseUrl/api/auth/login'); // یا آدرس سرور

  try {
    print('Sending request to: $url');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    print('Status Code: ${response.statusCode}');
    print('Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body) as Map<String, dynamic>;
      final storage = await SharedPreferences.getInstance();

      final username = responseData['username'] as String;
      await storage.setString('username', username);

      if (context.mounted) {
        showSnackBarMessagesuccess(context, username);
      }
      return 'success';
    } else {
      print('Login failed with status: ${response.statusCode}');
      if (context.mounted) {
        showSnackBarMessagefailure(context);
        return 'error';
      }
    }
  } catch (e) {
    // این پرینت به شما می‌گوید آیا ارتباط شبکه برقرار شده یا نه
    print('Error connecting to server: $e');
    if (context.mounted) {
      showSnackBarMessagefailure(context);
      return 'error';
    }
  }
  return 'error';
}