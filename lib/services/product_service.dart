import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:salemina_data/constants.dart';
import 'package:salemina_data/services/api.dart';

/// Uploads one photo and returns its URL; throws the message to show on failure.
Future<String> uploadImage(File file, String endpoint) async {
  try {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$endpoint'))
      ..files.add(await http.MultipartFile.fromPath('image', file.path));
    final response = await api.send(request);
    final body = await response.stream.bytesToString();
    if (response.statusCode == 200) return (jsonDecode(body) as Map)['filename'] as String;
    throw errorMessage(body, 'عکس آپلود نشد. دوباره امتحان کنید.');
  } on String {
    rethrow;
  } catch (_) {
    throw 'عکس آپلود نشد. اینترنت را بررسی کنید.';
  }
}
