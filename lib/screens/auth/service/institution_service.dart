import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:inspego/screens/auth/models/auth_models.dart';
import 'package:inspego/screens/auth/models/institution_models.dart';

class InstitutionService {
  static const String baseUrl = 'https://inspego.elitesportholding.com';

  static Map<String, String> _jsonHeaders() => const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  // --- institutions ---
  static Future<ApiResult<List<Institution>>> allInstitutions() async {
    final uri = Uri.parse('$baseUrl/api/institutions/all');
    final res = await http.get(uri, headers: _jsonHeaders());
    return _decodeList<Institution>(res, (m) => Institution.fromJson(m));
  }

  static Future<ApiResult<List<Institution>>> listInstitutions() async {
    final uri = Uri.parse('$baseUrl/api/institutions');
    final res = await http.get(uri, headers: _jsonHeaders());
    return _decodeList<Institution>(res, (m) => Institution.fromJson(m));
  }

  // --- inspectors for a given institution ---
  static Future<ApiResult<List<InspectorBrief>>> inspectorsByInstitution(int institutionId) async {
    final uri = Uri.parse('$baseUrl/api/institutions/$institutionId/inspectors');
    final res = await http.get(uri, headers: _jsonHeaders());
    return _decodeList<InspectorBrief>(res, (m) => InspectorBrief.fromJson(m));
  }

  // ---- robust list decoder (array or {data:[...]})
  static ApiResult<List<T>> _decodeList<T>(
    http.Response res,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    try {
      final dynamic decoded = jsonDecode(res.body);
      final ok = res.statusCode >= 200 && res.statusCode < 300;

      List listRaw;
      if (decoded is List) {
        listRaw = decoded;
      } else if (decoded is Map && decoded['data'] is List) {
        listRaw = decoded['data'] as List;
      } else {
        listRaw = const [];
      }

      final items = listRaw
          .where((e) => e is Map)
          .map((e) => fromJson((e as Map).cast<String, dynamic>()))
          .toList();

      if (ok) return ApiResult.ok(items);

      // error
      final errMap = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{'message': 'Unexpected error'};
      return ApiResult.err(ApiError.fromJson(errMap));
    } catch (_) {
      return ApiResult.err(ApiError(message: 'Network/parse error', status: res.statusCode));
    }
  }
}
