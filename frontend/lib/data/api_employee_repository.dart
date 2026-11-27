import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import '../models/employee.dart';
import 'employee_repository.dart';

class ApiEmployeeRepository implements EmployeeRepository {
  ApiEmployeeRepository({
    http.Client? client,
    String? baseUrl,
    this.timeout = const Duration(seconds: 15),
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;
  final Duration timeout;

  static const Map<String, String> _jsonHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  @override
  Future<EmployeeDirectory> fetchEmployees() async {
    final response = await _guard(
      () => _client.get(Uri.parse('$_baseUrl/employees'), headers: _jsonHeaders),
    );
    final body = _decode(response);

    final data = body['data'];
    final meta = body['meta'];

    if (data is! List || meta is! Map<String, dynamic>) {
      throw const ApiException('The API returned an unexpected response shape.');
    }

    return EmployeeDirectory(
      employees: data
          .map((item) => Employee.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      stats: EmployeeStats.fromJson(
        (meta['stats'] as Map<String, dynamic>?) ?? const {},
      ),
      departments: ((meta['departments'] as List<dynamic>?) ?? const [])
          .map((value) => value.toString())
          .toList(growable: false),
    );
  }

  @override
  Future<Employee> createEmployee(EmployeeDraft draft) async {
    final response = await _guard(
      () => _client.post(
        Uri.parse('$_baseUrl/employees'),
        headers: _jsonHeaders,
        body: jsonEncode(draft.toJson()),
      ),
    );

    return _employeeFrom(_decode(response));
  }

  @override
  Future<Employee> updateEmployee(int id, EmployeeDraft draft) async {
    final response = await _guard(
      () => _client.put(
        Uri.parse('$_baseUrl/employees/$id'),
        headers: _jsonHeaders,
        body: jsonEncode(draft.toJson()),
      ),
    );

    return _employeeFrom(_decode(response));
  }

  @override
  Future<void> deleteEmployee(int id) async {
    final response = await _guard(
      () => _client.delete(
        Uri.parse('$_baseUrl/employees/$id'),
        headers: _jsonHeaders,
      ),
    );

    if (response.statusCode == 204) return;
    _decode(response); // Throws a descriptive ApiException.
  }

  Employee _employeeFrom(Map<String, dynamic> body) {
    final data = body['data'];

    if (data is! Map<String, dynamic>) {
      throw const ApiException('The API returned an unexpected response shape.');
    }

    return Employee.fromJson(data);
  }

  Future<http.Response> _guard(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
    } on TimeoutException {
      throw const ApiException('The request timed out. Please try again.');
    } on http.ClientException {
      throw const ApiException(
        'Could not reach the Zylu API. Make sure the backend is running.',
      );
    }
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> body = const {};

    if (response.bodyBytes.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) body = decoded;
      } on FormatException {
        // Non-JSON error body; fall through to the status-code message.
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final message = body['message'] as String? ??
        'Request failed with status ${response.statusCode}.';

    if (response.statusCode == 422) {
      final fieldErrors = <String, String>{};
      final errors = body['errors'];

      if (errors is Map) {
        errors.forEach((field, messages) {
          if (messages is List && messages.isNotEmpty) {
            fieldErrors[field.toString()] = messages.first.toString();
          }
        });
      }

      throw ApiException(message, statusCode: 422, fieldErrors: fieldErrors);
    }

    throw ApiException(message, statusCode: response.statusCode);
  }
}
