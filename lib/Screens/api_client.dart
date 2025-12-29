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

Future<Map<String, dynamic>> getJson(String path) async {
  final cookie = await _getOrCreateJinnCookie();

  // ✅ make sure path starts with /
  final safePath = path.startsWith('/') ? path : '/$path';

  final uri = Uri.parse(baseUrl).resolve(safePath);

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

}
