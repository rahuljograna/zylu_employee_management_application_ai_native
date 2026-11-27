import '../core/formatters.dart';

/// Canonical values shared with the Laravel API. Kept in sync with
/// `App\Models\Employee::DEPARTMENTS` and `Employee::STATUSES`.
abstract final class EmployeeDepartments {
  static const List<String> all = [
    'Customer Success',
    'Design',
    'Engineering',
    'Finance',
    'Human Resources',
    'Marketing',
    'Operations',
    'Product',
    'Sales',
  ];
}

abstract final class EmployeeStatus {
  static const String active = 'active';
  static const String inactive = 'inactive';

  static const List<String> all = [active, inactive];
}

class Employee {
  const Employee({
    required this.id,
    required this.employeeCode,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.department,
    required this.designation,
    required this.joinedOn,
    required this.status,
    required this.yearsOfService,
    required this.isLongTenure,
    required this.isHighlighted,
  });

  final int id;
  final String employeeCode;
  final String firstName;
  final String lastName;
  final String fullName;
  final String email;
  final String? phone;
  final String department;
  final String designation;
  final DateTime joinedOn;
  final String status;
  final double yearsOfService;

  /// Both flags come from the API. The client deliberately does not recompute
  /// them, so the "active + more than 5 years" rule lives in exactly one place.
  final bool isLongTenure;
  final bool isHighlighted;

  bool get isActive => status == EmployeeStatus.active;

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: (json['id'] as num).toInt(),
      employeeCode: json['employee_code'] as String,
      firstName: json['first_name'] as String,
      lastName: json['last_name'] as String,
      fullName: json['full_name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String?,
      department: json['department'] as String,
      designation: json['designation'] as String,
      joinedOn: DateTime.parse(json['joined_on'] as String),
      status: json['status'] as String,
      yearsOfService: (json['years_of_service'] as num).toDouble(),
      isLongTenure: json['is_long_tenure'] as bool? ?? false,
      isHighlighted: json['is_highlighted'] as bool? ?? false,
    );
  }
}

/// Writable employee fields. `employee_code` is intentionally absent: the
/// backend generates it and ignores any client-supplied value.
class EmployeeDraft {
  const EmployeeDraft({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.department,
    required this.designation,
    required this.joinedOn,
    required this.status,
  });

  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String department;
  final String designation;
  final DateTime joinedOn;
  final String status;

  Map<String, dynamic> toJson() {
    final trimmedPhone = phone.trim();
    return {
      'first_name': firstName.trim(),
      'last_name': lastName.trim(),
      'email': email.trim().toLowerCase(),
      'phone': trimmedPhone.isEmpty ? null : trimmedPhone,
      'department': department,
      'designation': designation.trim(),
      'joined_on': isoDate(joinedOn),
      'status': status,
    };
  }
}

class EmployeeStats {
  const EmployeeStats({
    this.total = 0,
    this.active = 0,
    this.inactive = 0,
    this.highlighted = 0,
  });

  final int total;
  final int active;
  final int inactive;
  final int highlighted;

  static const EmployeeStats empty = EmployeeStats();

  factory EmployeeStats.fromJson(Map<String, dynamic> json) {
    return EmployeeStats(
      total: (json['total'] as num?)?.toInt() ?? 0,
      active: (json['active'] as num?)?.toInt() ?? 0,
      inactive: (json['inactive'] as num?)?.toInt() ?? 0,
      highlighted: (json['highlighted'] as num?)?.toInt() ?? 0,
    );
  }
}

class EmployeeDirectory {
  const EmployeeDirectory({
    required this.employees,
    required this.stats,
    required this.departments,
  });

  final List<Employee> employees;
  final EmployeeStats stats;
  final List<String> departments;
}
