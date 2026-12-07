import 'dart:convert';
import 'package:salemina_data/services/api.dart';
import 'package:salemina_data/constants.dart';

Future<Map<String, dynamic>> fetchProfileData(String username) async {
  final url = Uri.parse('$baseUrl/api/product/status/${Uri.encodeComponent(username)}');

  try {
    final response = await api.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      print('Failed to load user profile data: ${response.statusCode}');
      return {};
    }
  } catch (e) {
    print('Error fetching user profile data: $e');
    return {};
  }
}
