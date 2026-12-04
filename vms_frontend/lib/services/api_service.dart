import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/dashboard_summary.dart';
import '../models/driver.dart';
import '../models/enums.dart';
import '../models/maintenance_record.dart';
import '../models/page_response.dart';
import '../models/user.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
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
        if (decoded['fieldErrors'] is Map && (decoded['fieldErrors'] as Map).isNotEmpty) {
          final firstEntry = (decoded['fieldErrors'] as Map).entries.first;
          return '${firstEntry.key}: ${firstEntry.value}';
        }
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

  String _formatIsoDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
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

  // ==================== AUTH ====================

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

  Future<void> logout() async {
    _cachedToken = null;
    await StorageService.clearAuth();
  }

  // ==================== DASHBOARD ====================

  Future<DashboardSummary> getDashboardSummary() async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/dashboard/summary');
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return DashboardSummary.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to load dashboard summary: $e');
    }
  }

  // ==================== VEHICLES ====================

  Future<PageResponse<Vehicle>> getVehicles({
    String? search,
    VehicleStatus? status,
    String? make,
    int? driverId,
    bool? assigned,
    int page = 0,
    int size = 10,
    String sortBy = 'id',
    String sortDir = 'desc',
  }) async {
    final rootUrl = await baseUrl;
    await token;
    final queryParams = <String, String>{
      'page': '$page',
      'size': '$size',
      'sortBy': sortBy,
      'sortDir': sortDir,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null) 'status': status.name,
      if (make != null && make.trim().isNotEmpty) 'make': make.trim(),
      if (driverId != null) 'driverId': '$driverId',
      if (assigned != null) 'assigned': '$assigned',
    };
    final uri = Uri.parse('$rootUrl/api/vehicles').replace(queryParameters: queryParams);
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return PageResponse.fromJson(decoded, Vehicle.fromJson);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to retrieve vehicle inventory: $e');
    }
  }

  Future<List<String>> getDistinctMakes() async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/vehicles/makes');
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((e) => e.toString()).toList();
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to retrieve vehicle makes: $e');
    }
  }

  Future<Vehicle> getVehicleById(int id) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/vehicles/$id');
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return Vehicle.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to load vehicle details: $e');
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
        return Vehicle.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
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
        return Vehicle.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to update vehicle: $e');
    }
  }

  Future<Vehicle> updateVehicleStatus(int id, VehicleStatus status) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/vehicles/$id/status');
    try {
      final response = await http
          .patch(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({'status': status.name}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return Vehicle.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to update vehicle status: $e');
    }
  }

  Future<Vehicle> assignDriver(int vehicleId, int? driverId) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/vehicles/$vehicleId/assign-driver');
    try {
      final response = await http
          .put(
            uri,
            headers: _buildHeaders(),
            body: jsonEncode({'driverId': driverId}),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return Vehicle.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to assign driver: $e');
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

  // ==================== DRIVERS ====================

  Future<PageResponse<Driver>> getDrivers({
    String? search,
    DriverStatus? status,
    int page = 0,
    int size = 10,
    String sortBy = 'name',
    String sortDir = 'asc',
  }) async {
    final rootUrl = await baseUrl;
    await token;
    final queryParams = <String, String>{
      'page': '$page',
      'size': '$size',
      'sortBy': sortBy,
      'sortDir': sortDir,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null) 'status': status.name,
    };
    final uri = Uri.parse('$rootUrl/api/drivers').replace(queryParameters: queryParams);
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return PageResponse.fromJson(jsonDecode(response.body) as Map<String, dynamic>, Driver.fromJson);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to load drivers: $e');
    }
  }

  Future<List<DriverSummary>> getAllDriversList() async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/drivers/all');
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((e) => DriverSummary.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to load driver list: $e');
    }
  }

  Future<Driver> createDriver(Driver driver) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/drivers');
    try {
      final response = await http
          .post(uri, headers: _buildHeaders(), body: jsonEncode(driver.toJson()))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return Driver.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to create driver: $e');
    }
  }

  Future<Driver> updateDriver(int id, Driver driver) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/drivers/$id');
    try {
      final response = await http
          .put(uri, headers: _buildHeaders(), body: jsonEncode(driver.toJson()))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return Driver.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to update driver: $e');
    }
  }

  Future<void> deleteDriver(int id) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/drivers/$id');
    try {
      final response = await http
          .delete(uri, headers: _buildHeaders(jsonBody: false))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to delete driver: $e');
    }
  }

  // ==================== DOCUMENTS ====================

  Future<List<VehicleDocument>> getVehicleDocuments(int vehicleId) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/vehicles/$vehicleId/documents');
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to load vehicle documents: $e');
    }
  }

  Future<List<VehicleDocument>> getAllDocuments({
    ExpiryStatus? expiryStatus,
    DocumentType? documentType,
    String? search,
  }) async {
    final rootUrl = await baseUrl;
    await token;
    final queryParams = <String, String>{
      if (expiryStatus != null) 'expiryStatus': expiryStatus.name,
      if (documentType != null) 'documentType': documentType.name,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final uri = Uri.parse('$rootUrl/api/documents').replace(queryParameters: queryParams.isEmpty ? null : queryParams);
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to load documents: $e');
    }
  }

  Future<VehicleDocument> uploadVehicleDocument({
    required int vehicleId,
    required DocumentType documentType,
    String? documentNumber,
    String? title,
    DateTime? issueDate,
    DateTime? expiryDate,
    String? notes,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    return _sendDocumentMultipart(
      method: 'POST',
      path: '/api/vehicles/$vehicleId/documents',
      documentType: documentType,
      documentNumber: documentNumber,
      title: title,
      issueDate: issueDate,
      expiryDate: expiryDate,
      notes: notes,
      fileBytes: fileBytes,
      fileName: fileName,
    );
  }

  Future<VehicleDocument> updateVehicleDocument({
    required int documentId,
    required DocumentType documentType,
    String? documentNumber,
    String? title,
    DateTime? issueDate,
    DateTime? expiryDate,
    String? notes,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    return _sendDocumentMultipart(
      method: 'PUT',
      path: '/api/documents/$documentId',
      documentType: documentType,
      documentNumber: documentNumber,
      title: title,
      issueDate: issueDate,
      expiryDate: expiryDate,
      notes: notes,
      fileBytes: fileBytes,
      fileName: fileName,
    );
  }

  Future<VehicleDocument> _sendDocumentMultipart({
    required String method,
    required String path,
    required DocumentType documentType,
    String? documentNumber,
    String? title,
    DateTime? issueDate,
    DateTime? expiryDate,
    String? notes,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final rootUrl = await baseUrl;
    final activeToken = await token;
    final uri = Uri.parse('$rootUrl$path');
    try {
      final request = http.MultipartRequest(method, uri);
      if (activeToken != null && activeToken.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $activeToken';
      }
      request.fields['documentType'] = documentType.name;
      if (documentNumber != null && documentNumber.trim().isNotEmpty) {
        request.fields['documentNumber'] = documentNumber.trim();
      }
      if (title != null && title.trim().isNotEmpty) {
        request.fields['title'] = title.trim();
      }
      if (issueDate != null) {
        request.fields['issueDate'] = _formatIsoDate(issueDate);
      }
      if (expiryDate != null) {
        request.fields['expiryDate'] = _formatIsoDate(expiryDate);
      }
      if (notes != null && notes.trim().isNotEmpty) {
        request.fields['notes'] = notes.trim();
      }
      if (fileBytes != null && fileBytes.isNotEmpty) {
        request.files.add(http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: (fileName != null && fileName.isNotEmpty) ? fileName : 'document.bin',
        ));
      }

      final streamed = await request.send().timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return VehicleDocument.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to upload document: $e');
    }
  }

  Future<({Uint8List bytes, String contentType})> downloadDocumentBytes(int documentId) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/documents/$documentId/download');
    try {
      final response = await http
          .get(uri, headers: _buildHeaders(jsonBody: false))
          .timeout(const Duration(seconds: 20));
      if (response.statusCode == 200) {
        final contentType = response.headers['content-type'] ?? 'application/octet-stream';
        return (bytes: response.bodyBytes, contentType: contentType);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to download document: $e');
    }
  }

  Future<void> deleteDocument(int documentId) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/documents/$documentId');
    try {
      final response = await http
          .delete(uri, headers: _buildHeaders(jsonBody: false))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to delete document: $e');
    }
  }

  // ==================== MAINTENANCE ====================

  Future<List<MaintenanceRecord>> getVehicleMaintenance(int vehicleId) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/vehicles/$vehicleId/maintenance');
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final list = jsonDecode(response.body) as List<dynamic>;
        return list.map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>)).toList();
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to load vehicle maintenance history: $e');
    }
  }

  Future<PageResponse<MaintenanceRecord>> getAllMaintenance({
    int? vehicleId,
    MaintenanceType? type,
    String? search,
    int page = 0,
    int size = 10,
  }) async {
    final rootUrl = await baseUrl;
    await token;
    final queryParams = <String, String>{
      'page': '$page',
      'size': '$size',
      if (vehicleId != null) 'vehicleId': '$vehicleId',
      if (type != null) 'type': type.name,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final uri = Uri.parse('$rootUrl/api/maintenance').replace(queryParameters: queryParams);
    try {
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return PageResponse.fromJson(jsonDecode(response.body) as Map<String, dynamic>, MaintenanceRecord.fromJson);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to load maintenance records: $e');
    }
  }

  Future<MaintenanceRecord> createMaintenance(int vehicleId, MaintenanceRecord record) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/vehicles/$vehicleId/maintenance');
    try {
      final response = await http
          .post(uri, headers: _buildHeaders(), body: jsonEncode(record.toJson()))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return MaintenanceRecord.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to save maintenance record: $e');
    }
  }

  Future<MaintenanceRecord> updateMaintenance(int id, MaintenanceRecord record) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/maintenance/$id');
    try {
      final response = await http
          .put(uri, headers: _buildHeaders(), body: jsonEncode(record.toJson()))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return MaintenanceRecord.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to update maintenance record: $e');
    }
  }

  Future<void> deleteMaintenance(int id) async {
    final rootUrl = await baseUrl;
    await token;
    final uri = Uri.parse('$rootUrl/api/maintenance/$id');
    try {
      final response = await http
          .delete(uri, headers: _buildHeaders(jsonBody: false))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw ApiException(_parseErrorMessage(response), response.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Failed to delete maintenance record: $e');
    }
  }
}
