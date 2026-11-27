import 'package:flutter_test/flutter_test.dart';
import 'package:zylu_employees/core/formatters.dart';
import 'package:zylu_employees/models/employee.dart';

import '../helpers/fakes.dart';

void main() {
  group('Employee.fromJson', () {
    test('parses every field including the server-owned highlight flags', () {
      final employee = employeeFixture();

      expect(employee.id, 1);
      expect(employee.employeeCode, 'ZYL-0001');
      expect(employee.fullName, 'Ananya Sharma');
      expect(employee.email, 'ananya.sharma@zylu.com');
      expect(employee.department, 'Engineering');
      expect(employee.joinedOn, DateTime(2016, 4, 11));
      expect(employee.yearsOfService, 10.6);
      expect(employee.isLongTenure, isTrue);
      expect(employee.isHighlighted, isTrue);
      expect(employee.isActive, isTrue);
    });

    test('does not recompute the highlight rule on the client', () {
      // Server says "not highlighted" even though the tenure looks long:
      // the client must trust the API flag rather than deriving its own rule.
      final employee = employeeFixture(
        highlighted: false,
        longTenure: true,
        years: 12,
      );

      expect(employee.isLongTenure, isTrue);
      expect(employee.isHighlighted, isFalse);
    });

    test('handles null phone and missing optional flags defensively', () {
      final employee = Employee.fromJson({
        'id': 2,
        'employee_code': 'ZYL-0002',
        'first_name': 'Rohan',
        'last_name': 'Iyer',
        'full_name': 'Rohan Iyer',
        'email': 'rohan.iyer@zylu.com',
        'phone': null,
        'department': 'Engineering',
        'designation': 'Senior Backend Engineer',
        'joined_on': '2021-12-27',
        'status': 'active',
        'years_of_service': 4.9,
      });

      expect(employee.phone, isNull);
      expect(employee.isHighlighted, isFalse);
      expect(employee.isLongTenure, isFalse);
    });
  });

  group('EmployeeDraft', () {
    test('serialises to the API contract with a date-only joined_on', () {
      final draft = EmployeeDraft(
        firstName: '  Rahul ',
        lastName: ' Jograna ',
        email: '  RAHUL@ZYLU.COM ',
        phone: '  ',
        department: 'Engineering',
        designation: ' Full-Stack Engineer ',
        joinedOn: DateTime(2021, 6, 1),
        status: EmployeeStatus.active,
      );

      expect(draft.toJson(), {
        'first_name': 'Rahul',
        'last_name': 'Jograna',
        'email': 'rahul@zylu.com',
        'phone': null,
        'department': 'Engineering',
        'designation': 'Full-Stack Engineer',
        'joined_on': '2021-06-01',
        'status': 'active',
      });
    });
  });

  group('formatters', () {
    test('builds initials and handles empty names', () {
      expect(employeeInitials('Ananya', 'Sharma'), 'AS');
      expect(employeeInitials('', ''), '?');
    });

    test('formats tenure in months below one year and years above', () {
      expect(formatTenure(0.3), '4 mo');
      expect(formatTenure(0.01), '< 1 mo');
      expect(formatTenure(5.0), '5.0 yrs');
      expect(formatTenure(10.55), '10.6 yrs');
    });
  });

  group('EmployeeStats', () {
    test('parses the meta.stats payload', () {
      final stats = EmployeeStats.fromJson({
        'total': 14,
        'active': 12,
        'inactive': 2,
        'highlighted': 6,
      });

      expect(stats.total, 14);
      expect(stats.active, 12);
      expect(stats.inactive, 2);
      expect(stats.highlighted, 6);
    });
  });
}
