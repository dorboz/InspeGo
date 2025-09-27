import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:inspego/screens/auth/models/auth_models.dart';

class AuthService {
  static const String baseUrl = 'https://inspego.elitesportholding.com';
  static String? sessionToken;
  String? _token;

  String? get token => _token;

  void setToken(String? token) {
    _token = token;
    if (_token == null || _token!.isEmpty) {
      if (kDebugMode) debugPrint('ApiService token cleared');
      return;
    }

    // ⚠️ Vérifie la longueur avant substring
    final displayToken = _token!.length > 20
        ? _token!.substring(0, 20)
        : _token!;
    if (kDebugMode) debugPrint('ApiService token set: $displayToken...');
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    if (_token == null) {
      if (kDebugMode) debugPrint('API $method $path: No token, skipping');
      throw Exception('No auth token available');
    }

    final uri = Uri.parse('$baseUrl$path');
    final headers = {
      'Authorization': 'Bearer $_token',
      if (body != null && method != 'GET') 'Content-Type': 'application/json',
    };

    http.Response response;
    try {
      if (method == 'POST') {
        response = await http.post(
          uri,
          headers: headers,
          body: jsonEncode(body),
        );
      } else if (method == 'GET') {
        response = await http.get(uri, headers: headers);
      } else {
        throw Exception('Unsupported method: $method');
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Network error $method $path: $e');
      rethrow;
    }

    if (kDebugMode) {
      debugPrint('API $method $path → ${response.statusCode}');
      debugPrint('Request Headers: $headers');
      if (body != null) debugPrint('Request Body: ${jsonEncode(body)}');
      debugPrint(
        'Response Body: ${response.body.substring(0, 500)}...',
      ); // Truncate long bodies
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      final errorBody = response.body;
      if (kDebugMode) {
        debugPrint('API Error $path (${response.statusCode}): $errorBody');
      }
      // Parse Laravel error if possible
      try {
        final err = jsonDecode(errorBody);
        throw Exception(
          '${response.statusCode}: ${err['message'] ?? errorBody}',
        );
      } catch (_) {
        throw Exception('${response.statusCode}: $errorBody');
      }
    }
  }

  static Map<String, String> _jsonHeaders([bool withAuth = false]) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (withAuth && sessionToken != null) {
      headers['Authorization'] = 'Bearer $sessionToken';
    }
    return headers;
  }

  // ---- AUTH ----
  static Future<ApiResult<AuthSuccess>> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$baseUrl/api/login');
    final res = await http.post(
      uri,
      headers: _jsonHeaders(),
      body: jsonEncode({'email': email.trim(), 'password': password}),
    );
    if (kDebugMode) {
      debugPrint(
        'Raw login response: status ${res.statusCode}, body: ${res.body}',
      );
    }
    return _decode<AuthSuccess>(res, (m) => AuthSuccess.fromJson(m));
  }

  static Future<ApiResult<SimpleMessage>> logout() async {
    final uri = Uri.parse('$baseUrl/api/logout');
    final res = await http.post(
      uri,
      headers: _jsonHeaders(true),
      body: jsonEncode({}),
    );
    if (res.statusCode == 200) sessionToken = null;
    return _decode<SimpleMessage>(res, (m) => SimpleMessage.fromJson(m));
  }

  // ---- REGISTER ----
  /// role: "inspector" ou "teacher"

  static Future<ApiResult<AuthSuccess>> register({
    required String role,
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required int institutionId,
    int? inspectorId, // requis si role == teacher
  }) async {
    final uri = Uri.parse('$baseUrl/api/register');

    // corps réel envoyé
    final body = <String, dynamic>{
      'role': role,
      'name': name,
      'email': email.trim(),
      'password': password,
      'password_confirmation': passwordConfirmation,
      'institution_id': institutionId,
      if (role == 'teacher' && inspectorId != null) 'inspector_id': inspectorId,
    };

    // version masquée pour les logs
    final maskedBody = <String, dynamic>{
      ...body,
      'password': '***',
      'password_confirmation': '***',
    };

    if (kDebugMode) {
      debugPrint('[AuthService.register] → POST $uri');
      debugPrint('[AuthService.register] headers: ${_jsonHeaders()}');
      debugPrint('[AuthService.register] body  : $maskedBody');
    }

    final sw = Stopwatch()..start();
    http.Response res;
    try {
      res = await http.post(
        uri,
        headers: _jsonHeaders(),
        body: jsonEncode(body),
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[AuthService.register] ❌ network error: $e');
      }
      rethrow; // laisser la gestion à l’appelant / _decode si tu préfères
    } finally {
      sw.stop();
    }

    if (kDebugMode) {
      debugPrint(
        '[AuthService.register] ← status: ${res.statusCode} (${sw.elapsedMilliseconds}ms)',
      );
      debugPrint('[AuthService.register] response headers: ${res.headers}');
      // attention: ne pas loguer des payloads énormes en prod
      debugPrint('[AuthService.register] response body:\n${res.body}');
    }

    return _decode<AuthSuccess>(res, (m) => AuthSuccess.fromJson(m));
  }

  // ---- EMAIL / OTP ----
  static Future<ApiResult<SimpleMessage>> resendEmailOtp({
    required String email,
  }) async {
    final uri = Uri.parse('$baseUrl/api/resend-email-otp');
    final res = await http.post(
      uri,
      headers: _jsonHeaders(),
      body: jsonEncode({'email': email.trim()}),
    );
    return _decode<SimpleMessage>(res, (m) => SimpleMessage.fromJson(m));
  }

  static Future<ApiResult<SimpleMessage>> verifyEmailOtp({
    required String email,
    required String code,
  }) async {
    final uri = Uri.parse('$baseUrl/api/verify-email');
    final res = await http.post(
      uri,
      headers: _jsonHeaders(),
      body: jsonEncode({'email': email.trim(), 'code': code}),
    );
    return _decode<SimpleMessage>(res, (m) => SimpleMessage.fromJson(m));
  }

  // ---- PASSWORD / OTP ----
  static Future<ApiResult<SimpleMessage>> forgotPassword({
    required String email,
  }) async {
    final uri = Uri.parse('$baseUrl/api/password/forgot');
    final res = await http.post(
      uri,
      headers: _jsonHeaders(),
      body: jsonEncode({'email': email.trim()}),
    );
    return _decode<SimpleMessage>(res, (m) => SimpleMessage.fromJson(m));
  }

  static Future<ApiResult<SimpleMessage>> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    final uri = Uri.parse('$baseUrl/api/password/reset');
    final res = await http.post(
      uri,
      headers: _jsonHeaders(),
      body: jsonEncode({
        'email': email.trim(),
        'code': code,
        'password': password,
        'password_confirmation': passwordConfirmation,
      }),
    );
    return _decode<SimpleMessage>(res, (m) => SimpleMessage.fromJson(m));
  }

  // ---- helper ----
  static ApiResult<T> _decode<T>(
    http.Response res,
    T Function(Map<String, dynamic>) map,
  ) {
    Map<String, dynamic> _okPayload(dynamic decoded) {
      // Si l'API renvoie déjà un objet JSON (map), on le garde typé.
      if (decoded is Map<String, dynamic>) return decoded;
      // Sinon on l’emballe proprement sous "data" avec des clés String.
      return <String, dynamic>{'data': decoded};
    }

    Map<String, dynamic> _errPayload(dynamic decoded) {
      if (decoded is Map<String, dynamic>) return decoded;
      return <String, dynamic>{'message': 'Unexpected error'};
    }

    try {
      final dynamic decoded = jsonDecode(res.body);
      final bool ok = res.statusCode >= 200 && res.statusCode < 300;

      if (ok) {
        return ApiResult.ok(map(_okPayload(decoded)));
      } else {
        return ApiResult.err(ApiError.fromJson(_errPayload(decoded)));
      }
    } catch (_) {
      if (res.statusCode >= 200 && res.statusCode < 300) {
        // Fournit un Map<String, dynamic> explicite
        return ApiResult.ok(map(<String, dynamic>{'raw': res.body}));
      }
      return ApiResult.err(
        ApiError(message: 'Network/parse error', status: res.statusCode),
      );
    }
  }
}
