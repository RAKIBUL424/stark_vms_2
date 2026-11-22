import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../models/vehicle.dart';
import 'storage_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiService {
  static final ApiService instance = ApiService._internal();
  ApiService._internal();

  String? _cachedToken;
  String? _cachedBaseUrl;

  Future<String> get baseUrl async {
    if (_cachedBaseUrl != null) return _cachedBaseUrl!;
    _cachedBaseUrl = await StorageService.getBaseUrl();
    return _cachedBaseUrl!;
  }

  void setBaseUrl(String url) {
    _cachedBaseUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    StorageService.saveBaseUrl(_cachedBaseUrl!);
  }

  Future<String?> get token async {
    if (_cachedToken != null) return _cachedToken;
    _cachedToken = await StorageService.getToken();
    return _cachedToken;
  }

  void setToken(String? token) {
    _cachedToken = token;
  }

  Map<String, String> _buildHeaders({String? authToken, bool jsonBody = true}) {
    final headers = <String, String>{
      if (jsonBody) 'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final activeToken = authToken ?? _cachedToken;
    if (activeToken != null && activeToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $activeToken';
    }
    return headers;
  }

  String _parseErrorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        if (decoded['message'] != null) {
          return decoded['message'].toString();
        }
        if (decoded['error'] != null) {
          return decoded['error'].toString();
        }
      }
    } catch (_) {}
    if (response.statusCode == 401) {
      return 'Authentication failed. Please check credentials or sign in again.';
    }
    if (response.statusCode == 403) {
      return 'Access forbidden. Token may be invalid or expired.';
    }
    if (response.statusCode == 404) {
      return 'Resource not found.';
    }
    return 'Server returned error (Code: ${response.statusCode})';
  }

  Future<bool> checkHealth() async {
    try {
      final rootUrl = await baseUrl;
      final uri = Uri.parse('$rootUrl/api/hello');
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<AuthUser> login(String username, String password) async {
    final rootUrl = await baseUrl;
    final uri = Uri.parse('$rootUrl/api/auth/login');
    try {
      final response = await http
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({'username': username.trim(), 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final user = AuthUser.fromJson(data, fallbackUsername: username);
        _cachedToken = user.token;
        await StorageService.saveAuth(token: user.token, username: user.username);
        return user;
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Unable to connect to backend server at $rootUrl. Please verify the URL.');
    }
  }

  Future<AuthUser> register(String username, String password) async {
    final rootUrl = await baseUrl;
    final uri = Uri.parse('$rootUrl/api/auth/register');
    try {
      final response = await http
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({'username': username.trim(), 'password': password}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final user = AuthUser.fromJson(data, fallbackUsername: username);
        _cachedToken = user.token;
        await StorageService.saveAuth(token: user.token, username: user.username);
        return user;
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Unable to connect to backend server at $rootUrl.');
    }
  }

  Future<List<Vehicle>> getVehicles() async {
    final rootUrl = await baseUrl;
    await token; // ensures token is loaded into cache
    final uri = Uri.parse('$rootUrl/api/vehicles');
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body);
        return list.map((item) => Vehicle.fromJson(item as Map<String, dynamic>)).toList();
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to retrieve vehicle inventory: $e');
    }
  }

  Future<Vehicle> createVehicle(Vehicle vehicle) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/vehicles');
    try {
      final response = await http
          .post(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode(vehicle.toJson()),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return Vehicle.fromJson(jsonDecode(response.body));
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to save vehicle: $e');
    }
  }

  Future<Vehicle> updateVehicle(int id, Vehicle vehicle) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/vehicles/$id');
    try {
      final response = await http
          .put(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode(vehicle.toJson()),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return Vehicle.fromJson(jsonDecode(response.body));
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to update vehicle: $e');
    }
  }

  Future<void> deleteVehicle(int id) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/vehicles/$id');
    try {
      final response = await http
          .delete(uri, headers: _buildHeaders(jsonBody: false))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to delete vehicle: $e');
    }
  }

  Future<void> logout() async {
    _cachedToken = null;
    await StorageService.clearAuth();
  }
}
