import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zylu_employees/data/api_employee_repository.dart';
import 'package:zylu_employees/data/employee_repository.dart';
import 'package:zylu_employees/models/employee.dart';

Map<String, dynamic> employeeJson({int id = 1, bool highlighted = true}) => {
      'id': id,
      'employee_code': 'ZYL-0001',
      'first_name': 'Ananya',
      'last_name': 'Sharma',
      'full_name': 'Ananya Sharma',
      'email': 'ananya.sharma@zylu.com',
      'phone': '+91 98765 43210',
      'department': 'Engineering',
      'designation': 'Staff Engineer',
      'joined_on': '2016-04-11',
      'status': 'active',
      'years_of_service': 10.6,
      'is_long_tenure': true,
      'is_highlighted': highlighted,
    };

void main() {
  test('fetchEmployees parses data, stats, and departments', () async {
    late http.Request captured;

    final client = MockClient((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'data': [employeeJson()],
          'meta': {
            'total': 1,
            'stats': {
              'total': 14,
              'active': 12,
              'inactive': 2,
              'highlighted': 6,
            },
            'departments': ['Engineering', 'Sales'],
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final repository = ApiEmployeeRepository(
      client: client,
      baseUrl: 'http://example.test/api/v1',
    );

    final directory = await repository.fetchEmployees();

    expect(captured.url.toString(), 'http://example.test/api/v1/employees');
    expect(directory.employees.single.isHighlighted, isTrue);
    expect(directory.stats.highlighted, 6);
    expect(directory.departments, ['Engineering', 'Sales']);
  });

  test('createEmployee sends the draft and parses the created resource', () async {
    late http.Request captured;

    final client = MockClient((request) async {
      captured = request;
      return http.Response(
        jsonEncode({'data': employeeJson(id: 7, highlighted: false)}),
        201,
        headers: {'content-type': 'application/json'},
      );
    });

    final repository = ApiEmployeeRepository(
      client: client,
      baseUrl: 'http://example.test/api/v1',
    );

    final employee = await repository.createEmployee(
      EmployeeDraft(
        firstName: 'Rahul',
        lastName: 'Jograna',
        email: 'rahul@zylu.com',
        phone: '',
        department: 'Engineering',
        designation: 'Full-Stack Engineer',
        joinedOn: DateTime(2024, 6, 1),
        status: EmployeeStatus.active,
      ),
    );

    expect(captured.method, 'POST');
    expect(captured.headers['Content-Type'], contains('application/json'));

    final sent = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(sent['joined_on'], '2024-06-01');
    expect(sent['phone'], isNull);
    expect(employee.id, 7);
    expect(employee.isHighlighted, isFalse);
  });

  test('422 responses map Laravel field errors', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'message': 'The email has already been taken.',
          'errors': {
            'email': ['The email has already been taken.'],
            'joined_on': ['The joining date cannot be in the future.'],
          },
        }),
        422,
        headers: {'content-type': 'application/json'},
      );
    });

    final repository = ApiEmployeeRepository(
      client: client,
      baseUrl: 'http://example.test/api/v1',
    );

    expect(
      () => repository.fetchEmployees(),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 422)
            .having(
              (error) => error.fieldErrors['email'],
              'email error',
              'The email has already been taken.',
            ),
      ),
    );
  });

  test('404 responses surface the server message', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({'message': 'Employee not found.'}),
        404,
        headers: {'content-type': 'application/json'},
      );
    });

    final repository = ApiEmployeeRepository(
      client: client,
      baseUrl: 'http://example.test/api/v1',
    );

    expect(
      () => repository.deleteEmployee(99),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Employee not found.',
        ),
      ),
    );
  });
}
