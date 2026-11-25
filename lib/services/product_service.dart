import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:salemina_data/shared/popup.dart';
import 'package:salemina_data/constants.dart';

Future<String?> _uploadImage(
  BuildContext context,
  File imageFile,
  String endpoint,
  String successMessage,
) async {
  _showLoadingDialog(context);
  final url = '$baseUrl$endpoint';

  try {
    final request = http.MultipartRequest('POST', Uri.parse(url));
    request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));

    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();

    if (context.mounted) Navigator.of(context).pop();

    if (streamedResponse.statusCode == 200) {
      final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
      final filename = decoded['filename'] as String?;
      if (context.mounted) {
        popUp(context, successMessage);
      }
      return filename;
    } else {
      if (context.mounted) {
        _showPopup(context, "خطا در آپلود عکس");
      }
      return null;
    }
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context).pop();
      _showPopup(context, "خطا در ارتباط با سرور هنگام آپلود عکس");
    }
    return null;
  }
}

Future<String?> uploadMainImageApi(BuildContext context, File imageFile) {
  return _uploadImage(
    context,
    imageFile,
    '/api/product/image/main',
    ".عکس با موفقیت آپلود گردید",
  );
}

Future<String?> uploadInfoImageApi(BuildContext context, File imageFile) {
  return _uploadImage(
    context,
    imageFile,
    '/api/product/image',
    ".عکس با موفقیت آپلود گردید",
  );
}

Future<String?> uploadExtraImageApi(BuildContext context, File imageFile) {
  return _uploadImage(
    context,
    imageFile,
    '/api/product/image/extra',
    'عکس با موفقیت اضافه شد',
  );
}

void _showLoadingDialog(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => const Center(
      child: CircularProgressIndicator(),
    ),
  );
}

void _showPopup(BuildContext context, String message) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}