import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  final String baseUrl;
  ApiClient({required this.baseUrl});

  Future<String> _getOrCreateJinnCookie() async {
    final sp = await SharedPreferences.getInstance();
    var v = sp.getString('jinntv_cookie');
    if (v != null && v.isNotEmpty) return v;

    v = DateTime.now().microsecondsSinceEpoch.toString();
    await sp.setString('jinntv_cookie', v);
    return v;
  }

  /// ✅ MERGED: optional query support
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final cookie = await _getOrCreateJinnCookie();
    final safePath = path.startsWith('/') ? path : '/$path';

    Uri uri = Uri.parse(baseUrl).resolve(safePath);
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }

    final res = await http.get(
      uri,
      headers: {
        'Accept': 'application/json',
        'Cookie': 'jinntv=$cookie',
      },
    );

    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}: ${res.body}');
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid JSON response');
    }
    return decoded;
  }

  /// ✅ NEW: catalog API helper
  Future<Map<String, dynamic>> fetchCatalog({
    int categoryId = 0,
    String q = "",
  }) {
    return getJson(
      "/api_forApp/catalog.php",
      query: {
        "category_id": categoryId.toString(),
        "q": q,
      },
    );
  }
}
