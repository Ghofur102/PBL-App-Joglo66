import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:pbl_app_joglo66/constants/api_endpoints.dart';
import 'package:pbl_app_joglo66/services/api_client.dart';

class ExpenseService {
  static Future<void> _attachImageFile(
    http.MultipartRequest request, {
    String? imagePath,
    Uint8List? imageBytes,
    String? imageFileName,
  }) async {
    if (imageBytes != null && imageBytes.isNotEmpty) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: imageFileName ?? 'upload.jpg',
        ),
      );
      return;
    }

    if (!kIsWeb && imagePath != null && imagePath.isNotEmpty) {
      try {
        final XFile source = XFile(imagePath);
        final Uint8List bytes = await source.readAsBytes();
        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            bytes,
            filename: imageFileName ?? source.name,
          ),
        );
      } catch (_) {
        // Ignore path-based fallback if the current platform does not expose a usable file path.
      }
    }
  }

  static Future<List<dynamic>> getExpenses() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiEndpoints.listExpense));
      final jsonData = json.decode(response.body);

      if (response.statusCode == 200 && jsonData['success'] == true) {
        return jsonData['data'] ?? [];
      }
      throw FormatException(jsonData['message'] ?? "Gagal mengambil data pengeluaran");
    } catch (e) {
      rethrow;
    }
  }

  static Future<List<String>> getCategories() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiEndpoints.expenseCategories));
      final jsonData = json.decode(response.body);

      if (response.statusCode == 200 && jsonData['success'] == true) {
        return List<String>.from(jsonData['data'] ?? []);
      }
      throw FormatException(jsonData['message'] ?? "Gagal mengambil daftar kategori");
    } catch (e) {
      rethrow;
    }
  }

  static Future<bool> addExpense({
    required String name,
    required String category,
    required int quantity,
    required int unitPrice,
    required String date,
    required String note,
    String? imagePath,
    Uint8List? imageBytes,
    String? imageFileName,
  }) async {
    try {
      final url = Uri.parse(ApiEndpoints.createExpense);
      final request = http.MultipartRequest("POST", url);

      request.fields['name'] = name;
      request.fields['category'] = category;
      request.fields['quantity'] = quantity.toString();
      request.fields['unit_price'] = unitPrice.toString();
      request.fields['date'] = date;
      request.fields['note'] = note;

      await _attachImageFile(
        request,
        imagePath: imagePath,
        imageBytes: imageBytes,
        imageFileName: imageFileName,
      );

      final response = await ApiClient.sendMultipart(request);
      return (response.statusCode == 200 || response.statusCode == 201);
    } catch (e) {
      throw FormatException(e.toString());
    }
  }

  static Future<bool> updateExpense({
    required int id,
    required String name,
    required String category,
    required int quantity,
    required int unitPrice,
    required String date,
    required String note,
    String? imagePath,
    Uint8List? imageBytes,
    String? imageFileName,
  }) async {
    try {
      final url = Uri.parse('${ApiEndpoints.updateExpense}/$id');
      final request = http.MultipartRequest("POST", url);

      request.fields['name'] = name;
      request.fields['category'] = category;
      request.fields['quantity'] = quantity.toString();
      request.fields['unit_price'] = unitPrice.toString();
      request.fields['date'] = date;
      request.fields['note'] = note;

      await _attachImageFile(
        request,
        imagePath: imagePath,
        imageBytes: imageBytes,
        imageFileName: imageFileName,
      );

      final response = await ApiClient.sendMultipart(request);
      return (response.statusCode == 200 || response.statusCode == 201);
    } catch (e) {
      throw FormatException(e.toString());
    }
  }

  static Future<bool> deleteExpense(int id) async {
    try {
      final response = await ApiClient.post(Uri.parse('${ApiEndpoints.deleteExpense}/$id'), body: jsonEncode({}));
      final jsonData = json.decode(response.body);
      return (response.statusCode == 200 && jsonData['success'] == true);
    } catch (e) {
      throw FormatException(e.toString());
    }
  }
}
