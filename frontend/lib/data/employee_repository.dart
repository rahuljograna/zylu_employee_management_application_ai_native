import '../models/employee.dart';

/// Thrown for any non-2xx API response or transport failure.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;

  /// Laravel 422 payload mapped to `{field: first error message}`.
  final Map<String, String> fieldErrors;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// The UI depends on this interface, not the HTTP implementation, so widget
/// tests can inject an in-memory fake.
abstract interface class EmployeeRepository {
  Future<EmployeeDirectory> fetchEmployees();

  Future<Employee> createEmployee(EmployeeDraft draft);

  Future<Employee> updateEmployee(int id, EmployeeDraft draft);

  Future<void> deleteEmployee(int id);
}
