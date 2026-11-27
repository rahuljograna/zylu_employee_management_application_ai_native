import 'package:zylu_employees/core/formatters.dart';
import 'package:zylu_employees/data/employee_repository.dart';
import 'package:zylu_employees/models/employee.dart';

Employee employeeFixture({
  int id = 1,
  String firstName = 'Ananya',
  String lastName = 'Sharma',
  String status = EmployeeStatus.active,
  bool highlighted = true,
  bool longTenure = true,
  double years = 10.6,
  String department = 'Engineering',
  String designation = 'Staff Engineer',
  String joinedOn = '2016-04-11',
  String? phone = '+91 98765 43210',
}) {
  return Employee.fromJson({
    'id': id,
    'employee_code': 'ZYL-${id.toString().padLeft(4, '0')}',
    'first_name': firstName,
    'last_name': lastName,
    'full_name': '$firstName $lastName',
    'email': '${firstName.toLowerCase()}.${lastName.toLowerCase()}@zylu.com',
    'phone': phone,
    'department': department,
    'designation': designation,
    'joined_on': joinedOn,
    'status': status,
    'years_of_service': years,
    'is_long_tenure': longTenure,
    'is_highlighted': highlighted,
  });
}

EmployeeStats statsFor(List<Employee> employees) {
  return EmployeeStats(
    total: employees.length,
    active: employees.where((employee) => employee.isActive).length,
    inactive: employees.where((employee) => !employee.isActive).length,
    highlighted: employees.where((employee) => employee.isHighlighted).length,
  );
}

class FakeEmployeeRepository implements EmployeeRepository {
  FakeEmployeeRepository({
    List<Employee>? employees,
    EmployeeStats? stats,
    this.failure,
  })  : employees = employees ?? [],
        stats = stats ?? statsFor(employees ?? []);

  List<Employee> employees;
  EmployeeStats stats;
  Object? failure;
  Object? createFailure;

  int fetchCount = 0;
  EmployeeDraft? lastCreatedDraft;
  EmployeeDraft? lastUpdatedDraft;
  int? lastUpdatedId;
  int? lastDeletedId;
  int _nextId = 100;

  @override
  Future<EmployeeDirectory> fetchEmployees() async {
    fetchCount++;
    final error = failure;
    if (error != null) throw error;

    return EmployeeDirectory(
      employees: List.of(employees),
      stats: stats,
      departments: EmployeeDepartments.all,
    );
  }

  @override
  Future<Employee> createEmployee(EmployeeDraft draft) async {
    final error = createFailure;
    if (error != null) throw error;

    lastCreatedDraft = draft;

    final employee = employeeFixture(
      id: _nextId++,
      firstName: draft.firstName,
      lastName: draft.lastName,
      status: draft.status,
      highlighted: false,
      longTenure: false,
      years: 0.1,
      department: draft.department,
      designation: draft.designation,
      joinedOn: isoDate(draft.joinedOn),
      phone: draft.phone,
    );

    employees = [...employees, employee];
    stats = statsFor(employees);
    return employee;
  }

  @override
  Future<Employee> updateEmployee(int id, EmployeeDraft draft) async {
    lastUpdatedId = id;
    lastUpdatedDraft = draft;

    final updated = employeeFixture(
      id: id,
      firstName: draft.firstName,
      lastName: draft.lastName,
      status: draft.status,
      highlighted: false,
      longTenure: false,
      years: 0.1,
      department: draft.department,
      designation: draft.designation,
      joinedOn: isoDate(draft.joinedOn),
      phone: draft.phone,
    );

    employees = [
      for (final employee in employees)
        if (employee.id == id) updated else employee,
    ];
    stats = statsFor(employees);
    return updated;
  }

  @override
  Future<void> deleteEmployee(int id) async {
    lastDeletedId = id;
    employees = employees.where((employee) => employee.id != id).toList();
    stats = statsFor(employees);
  }
}
