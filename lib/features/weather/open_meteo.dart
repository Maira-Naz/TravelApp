import 'dart:convert';
import 'package:http/http.dart' as http;

/// Open-Meteo (weather screen + alerts). Free: non-commercial only.
/// Paid plan lo to key yahan paste karo.
const openMeteoKey = '';

/// Internet na ho to throw karta hai; server error pe null.
Future<Map<String, dynamic>?> openMeteo(String service, String path, Map<String, String> query) async {
  final host = '${openMeteoKey.isEmpty ? '' : 'customer-'}$service.open-meteo.com';
  final url = Uri.https(host, path, {...query, if (openMeteoKey.isNotEmpty) 'apikey': openMeteoKey});
  final res = await http.get(url).timeout(const Duration(seconds: 12));
  return res.statusCode == 200 ? jsonDecode(res.body) as Map<String, dynamic> : null;
}

/// Naam se jagah: pehle Pakistan, phir poori dunya.
Future<Map<String, dynamic>?> findPlace(String name) async {
  final n = name.replaceAll(RegExp(r'\s+valley$', caseSensitive: false), '').trim();
  for (final country in ['PK', null]) {
    final j = await openMeteo('geocoding-api', '/v1/search', {'name': n, 'count': '1', if (country != null) 'countryCode': country});
    final r = j?['results'] as List?;
    if (r != null && r.isNotEmpty) return Map<String, dynamic>.from(r.first);
  }
  return null;
}
