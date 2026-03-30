import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiServicce {
  static const String baseUrl = "http://192.168.1.113:3000";

  // REGISTER
  Future<http.Response> register(
      String name, String email, String password) async {
    final url = Uri.parse("$baseUrl/api/auth/register");

    return await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "name": name,
        "email": email,
        "password": password,
      }),
    );
  }

  // LOGIN
  Future<http.Response> login(String email, String password) async {
    final url = Uri.parse("$baseUrl/api/auth/login");

    return await http.post(
      url,
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": email,
        "password": password,
      }),
    );
  }

  Future<http.StreamedResponse> createProduct({
    required String token,
    required String name,
    required String description,
    required String price,
    File? image,
  }) async {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse("$baseUrl/api/products"),
    );

    request.headers['Authorization'] = "Bearer $token";

    request.fields['name'] = name;
    request.fields['description'] = description;
    request.fields['price'] = price;

    if (image != null) {
      request.files.add(
        await http.MultipartFile.fromPath('image', image.path),
      );
    }

    return await request.send();
  }


  Future<List<dynamic>> getProducts() async {
    final url = Uri.parse("$baseUrl/api/products");

    final response = await http.get(url);

    final data = jsonDecode(response.body);

    return data['data'];
  }



  Future<http.Response> deleteProduct(
      String token, String productId) async {
    final url = Uri.parse("$baseUrl/api/products/$productId");

    return await http.delete(
      url,
      headers: {
        "Authorization": "Bearer $token",
      },
    );
  }


  /// ADD PRODUCT
  Future addProduct({
    required String name,
    required String description,
    required String price,
    required List<File> images,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString("token");

    var request = http.MultipartRequest(
      'POST',
      Uri.parse("$baseUrl/api/products"),
    );

    request.headers['Authorization'] = "Bearer $token";

    request.fields['name'] = name;
    request.fields['description'] = description;
    request.fields['price'] = price;

    if (images.isNotEmpty) {
      request.files.add(
        await http.MultipartFile.fromPath('image', images.first.path),
      );
    }

    return await request.send();
  }



  Future updateProduct({
    required String productId,
    required String name,
    required String description,
    required String price,
    required List<File> images,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString("token");

    var request = http.MultipartRequest(
      'PUT',
      Uri.parse("$baseUrl/api/products/$productId"),
    );

    request.headers['Authorization'] = "Bearer $token";

    request.fields['name'] = name;
    request.fields['description'] = description;
    request.fields['price'] = price;

    if (images.isNotEmpty) {
      request.files.add(
        await http.MultipartFile.fromPath('image', images.first.path),
      );
    }

    return await request.send();
  }
}