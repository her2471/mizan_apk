import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

class MizanApiService {
  MizanApiService({
    required String baseUrl,
    this.timeout = const Duration(seconds: 20),
  }) : baseUrl = _normalizeBaseUrl(baseUrl);

  final String baseUrl;
  final Duration timeout;
  String? _token;

  String? get token => _token;
  void setToken(String? token) => _token = token;

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  Map<String, String> _headers() => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (_token != null && _token!.isNotEmpty)
          'Authorization': 'Bearer $_token',
      };

  Future> login(String email, String password) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl/login.php'),
          headers: _headers(),
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(timeout);
    final body = _decodeMap(res.body, statusCode: res.statusCode);
    if (res.statusCode == 200 && body['ok'] == true) {
      _token = body['token'] as String?;
      return body;
    }
    throw Exception(body['message'] ?? 'Login gagal (${res.statusCode})');
  }

  Future<void> logout() async {
    if (_token == null || _token!.isEmpty) return;
    try {
      await http
          .post(Uri.parse('$baseUrl/logout.php'), headers: _headers())
          .timeout(timeout);
    } finally {
      _token = null;
    }
  }

  Future> me() async {
    final res = await http
        .get(Uri.parse('$baseUrl/me.php'), headers: _headers())
        .timeout(timeout);
    final body = _decodeMap(res.body, statusCode: res.statusCode);
    if (res.statusCode == 200 && body['ok'] == true) {
      final user = body['user'];
      if (user is Map<String, dynamic>) return user;
      throw Exception('Format profil tidak valid');
    }
    throw Exception(body['message'] ?? 'Gagal cek profil (${res.statusCode})');
  }

  Future<List<dynamic>> fetchEquipment({String query = ''}) async {
    final uri = Uri.parse('$baseUrl/equipment.php').replace(
      queryParameters: query.isNotEmpty ? {'q': query} : null,
    );
    return _getList(uri, 'alat');
  }

  Future<List<dynamic>> fetchBookings({int limit = 20, int offset = 0}) =>
      _getList(
        Uri.parse('$baseUrl/bookings.php?limit=$limit&offset=$offset'),
        'booking',
      );

  Future<List<dynamic>> fetchRentals({int limit = 20, int offset = 0}) =>
      _getList(
        Uri.parse('$baseUrl/rentals.php?limit=$limit&offset=$offset'),
        'rental',
      );

  Future<List<dynamic>> fetchInvoices({int limit = 20, int offset = 0}) =>
      _getList(
        Uri.parse('$baseUrl/invoices.php?limit=$limit&offset=$offset'),
        'invoice',
      );

  Future<List<dynamic>> fetchQuotations({int limit = 20, int offset = 0}) =>
      _getList(
        Uri.parse('$baseUrl/quotations.php?limit=$limit&offset=$offset'),
        'quotation',
      );

  Future<List<dynamic>> fetchNda({int limit = 20, int offset = 0}) =>
      _getList(
        Uri.parse('$baseUrl/nda.php?limit=$limit&offset=$offset'),
        'NDA',
      );

  Future<List<dynamic>> _getList(Uri uri, String label) async {
    final res = await http.get(uri, headers: _headers()).timeout(timeout);
    final body = _decodeMap(res.body, statusCode: res.statusCode);
    if (res.statusCode == 200 && body['ok'] == true && body['data'] is List) {
      return body['data'] as List<dynamic>;
    }
    throw Exception(body['message'] ?? 'Gagal memuat $label (${res.statusCode})');
  }

  Map<String, dynamic> _decodeMap(String raw, {required int statusCode}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return {
        'ok': false,
        'message': 'Respons kosong (HTTP $statusCode)',
      };
    }
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return {
        'ok': false,
        'message': 'Format JSON bukan object (HTTP $statusCode)',
      };
    } catch (_) {
      final singleLine = trimmed.replaceAll(RegExp(r'\s+'), ' ');
      final preview = singleLine.length > 180
          ? '${singleLine.substring(0, 180)}...'
          : singleLine;
      final lower = trimmed.toLowerCase();
      final looksLikeChallenge = trimmed.contains('__test=') ||
          lower.contains('aes.js') ||
          lower.contains('slowaes') ||
          lower.contains('<html');
      final reason = looksLikeChallenge
          ? 'kemungkinan challenge/HTML hosting'
          : 'bukan JSON valid';
      return {
        'ok': false,
        'message': 'HTTP $statusCode ($reason): $preview',
      };
    }
  }
}
