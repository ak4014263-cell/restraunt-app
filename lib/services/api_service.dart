import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:restaurant/services/api_config.dart';
import 'package:restaurant/utils/preferences.dart';

/// Central API Service with automatic token management and refresh
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  Future<String?> _getAccessToken() async {
    final token = Preferences.getString(Preferences.accessToken);
    return token.isEmpty ? null : token;
  }

  Future<String?> _getRefreshToken() async {
    final token = Preferences.getString(Preferences.refreshToken);
    return token.isEmpty ? null : token;
  }

  Future<void> _saveTokens(String accessToken, String refreshToken) async {
    await Preferences.setString(Preferences.accessToken, accessToken);
    await Preferences.setString(Preferences.refreshToken, refreshToken);
  }

  Future<void> _clearTokens() async {
    await Preferences.clearKeyData(Preferences.accessToken);
    await Preferences.clearKeyData(Preferences.refreshToken);
  }

  Future<String?>? _refreshInFlight;

  Future<String?> _refreshAccessToken() {
    final existing = _refreshInFlight;
    if (existing != null) return existing;
    final future = _doRefreshAccessToken();
    _refreshInFlight = future.whenComplete(() {
      _refreshInFlight = null;
    });
    return _refreshInFlight!;
  }

  Future<String?> _doRefreshAccessToken() async {
    final refreshToken = await _getRefreshToken();
    if (refreshToken == null) return null;

    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}${ApiConfig.refresh}'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refreshToken': refreshToken}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        await _saveTokens(data['accessToken'], data['refreshToken']);
        return data['accessToken'];
      }
      if (response.statusCode == 401) {
        await _clearTokens();
      }
    } catch (e) {
      print('Token refresh failed: $e');
    }

    return null;
  }

  Future<Map<String, String>> _getHeaders({bool needsAuth = true}) async {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (needsAuth) {
      final token = await _getAccessToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  Future<http.Response> get(
    String endpoint, {
    Map<String, String>? queryParams,
    bool needsAuth = true,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$endpoint')
        .replace(queryParameters: queryParams);

    final response = await http.get(
      uri,
      headers: await _getHeaders(needsAuth: needsAuth),
    );

    if (response.statusCode == 401 && needsAuth) {
      final newToken = await _refreshAccessToken();
      if (newToken != null) {
        return await get(endpoint, queryParams: queryParams, needsAuth: needsAuth);
      }
    }

    return response;
  }

  Future<http.Response> post(
    String endpoint,
    Map<String, dynamic> body, {
    bool needsAuth = true,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: await _getHeaders(needsAuth: needsAuth),
      body: jsonEncode(body),
    );

    if (response.statusCode == 401 && needsAuth) {
      final newToken = await _refreshAccessToken();
      if (newToken != null) {
        return await post(endpoint, body, needsAuth: needsAuth);
      }
    }

    return response;
  }

  Future<http.Response> put(
    String endpoint,
    Map<String, dynamic> body, {
    bool needsAuth = true,
  }) async {
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: await _getHeaders(needsAuth: needsAuth),
      body: jsonEncode(body),
    );

    if (response.statusCode == 401 && needsAuth) {
      final newToken = await _refreshAccessToken();
      if (newToken != null) {
        return await put(endpoint, body, needsAuth: needsAuth);
      }
    }

    return response;
  }

  Future<http.Response> patch(
    String endpoint,
    Map<String, dynamic> body, {
    bool needsAuth = true,
  }) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: await _getHeaders(needsAuth: needsAuth),
      body: jsonEncode(body),
    );

    if (response.statusCode == 401 && needsAuth) {
      final newToken = await _refreshAccessToken();
      if (newToken != null) {
        return await patch(endpoint, body, needsAuth: needsAuth);
      }
    }

    return response;
  }

  Future<http.Response> delete(
    String endpoint, {
    bool needsAuth = true,
  }) async {
    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}$endpoint'),
      headers: await _getHeaders(needsAuth: needsAuth),
    );

    if (response.statusCode == 401 && needsAuth) {
      final newToken = await _refreshAccessToken();
      if (newToken != null) {
        return await delete(endpoint, needsAuth: needsAuth);
      }
    }

    return response;
  }

  Future<http.Response> uploadFile(File file, {bool retryOn401 = true}) async {
    final token = await _getAccessToken();

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}${ApiConfig.upload}'),
    );

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamedResponse = await request.send().timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamedResponse).timeout(const Duration(seconds: 60));

    if (response.statusCode == 401 && retryOn401) {
      final newToken = await _refreshAccessToken();
      if (newToken != null) {
        return await uploadFile(file, retryOn401: false);
      }
    }

    return response;
  }

  bool isSuccess(http.Response response) {
    return response.statusCode >= 200 && response.statusCode < 300;
  }

  Map<String, dynamic> parseResponse(http.Response response) {
    if (response.body.isEmpty) return {};
    return jsonDecode(response.body);
  }

  String getErrorMessage(http.Response response) {
    try {
      final data = jsonDecode(response.body);
      return data['message'] ?? 'An error occurred';
    } catch (e) {
      return 'An error occurred';
    }
  }

  Future<void> clearSession() async {
    await _clearTokens();
  }
}
