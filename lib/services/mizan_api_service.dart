import 'dart:convert';
import 'package:http/http.dart' as http;

class MizanApiService {
  MizanApiService({required this.baseUrl});

  final String baseUrl;
  String? _token;

  String? get token => _token;
  void setToken(String? token) => _token = token;

  Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        if (_token != null && _token!.isNotEmpty)
          'Authorization': 'Bearer $_token',
      };

  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/login.php'),
      headers: _headers(),
      body: jsonEncode({'email': email, 'password': password}),
    );
    final body = _decodeMap(res.body);
    if (res.statusCode == 200 && body['ok'] == true) {
      _token = body['token'] as String?;
      return body;
    }
    throw Exception(body['message'] ?? 'Login gagal (${res.statusCode})');
  }

  Future<void> logout() async {
    if (_token == null || _token!.isEmpty) return;
    await http.post(Uri.parse('$baseUrl/logout.php'), headers: _headers());
    _token = null;
  }

  Future<Map<String, dynamic>> me() async {
    final res = await http.get(Uri.parse('$baseUrl/me.php'), headers: _headers());
    final body = _decodeMap(res.body);
    if (res.statusCode == 200 && body['ok'] == true) {
      return body['user'] as Map<String, dynamic>;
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
    final res = await http.get(uri, headers: _headers());
    final body = _decodeMap(res.body);
    if (res.statusCode == 200 && body['ok'] == true && body['data'] is List) {
      return body['data'] as List<dynamic>;
    }
    throw Exception(body['message'] ?? 'Gagal memuat $label (${res.statusCode})');
  }

  Map<String, dynamic> _decodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? decoded
          : {'ok': false, 'message': 'Format respons tidak valid'};
    } catch (_) {
      return {
        'ok': false,
        'message': 'Respons bukan JSON (kemungkinan terkena challenge hosting)',
      };
    }
  }
}
