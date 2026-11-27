import 'package:flutter_test/flutter_test.dart';
import 'package:zylu_employees/data/employee_repository.dart';
import 'package:zylu_employees/models/employee.dart';
import 'package:zylu_employees/state/employee_controller.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeEmployeeRepository repository;
  late EmployeeController controller;

  final ananya = employeeFixture(
    id: 1,
    firstName: 'Ananya',
    lastName: 'Sharma',
    highlighted: true,
  );
  final rohan = employeeFixture(
    id: 2,
    firstName: 'Rohan',
    lastName: 'Iyer',
    highlighted: false,
    longTenure: false,
    years: 4.9,
    joinedOn: '2021-12-27',
    designation: 'Senior Backend Engineer',
  );
  final sneha = employeeFixture(
    id: 3,
    firstName: 'Sneha',
    lastName: 'Patel',
    status: EmployeeStatus.inactive,
    highlighted: false,
    longTenure: true,
    years: 7,
    department: 'Human Resources',
    joinedOn: '2019-11-27',
  );

  setUp(() {
    repository = FakeEmployeeRepository(employees: [ananya, rohan, sneha]);
    controller = EmployeeController(repository: repository);
  });

  tearDown(() => controller.dispose());

  test('load exposes employees and unfiltered stats', () async {
    await controller.load();

    expect(controller.status, DirectoryStatus.ready);
    expect(controller.employees, hasLength(3));
    expect(controller.stats.total, 3);
    expect(controller.stats.highlighted, 1);
    expect(controller.visibleEmployees, hasLength(3));
    expect(controller.departments, EmployeeDepartments.all);
  });

  test('search matches name, email, code, department, and designation', () async {
    await controller.load();

    controller.setSearch('rohan');
    expect(controller.visibleEmployees.map((e) => e.id), [2]);

    controller.setSearch('human resources');
    expect(controller.visibleEmployees.map((e) => e.id), [3]);

    controller.setSearch('ZYL-0001');
    expect(controller.visibleEmployees.map((e) => e.id), [1]);

    controller.setSearch('backend');
    expect(controller.visibleEmployees.map((e) => e.id), [2]);

    controller.setSearch('nobody');
    expect(controller.visibleEmployees, isEmpty);
  });

  test('status and long-tenure filters narrow the list', () async {
    await controller.load();

    controller.setFilter(EmployeeFilter.active);
    expect(controller.visibleEmployees.map((e) => e.id), [1, 2]);

    controller.setFilter(EmployeeFilter.inactive);
    expect(controller.visibleEmployees.map((e) => e.id), [3]);

    controller.setFilter(EmployeeFilter.longTenure);
    expect(controller.visibleEmployees.map((e) => e.id), [1]);
  });

  test('department filter combines with search', () async {
    await controller.load();

    controller.setDepartment('Human Resources');
    expect(controller.visibleEmployees.map((e) => e.id), [3]);

    controller.setSearch('rohan');
    expect(controller.visibleEmployees, isEmpty);

    controller.clearFilters();
    expect(controller.hasActiveFilters, isFalse);
    expect(controller.visibleEmployees, hasLength(3));
  });

  test('load failure surfaces an error state with the API message', () async {
    repository.failure = const ApiException(
      'Could not reach the Zylu API.',
      statusCode: 500,
    );

    await controller.load();

    expect(controller.status, DirectoryStatus.error);
    expect(controller.errorMessage, 'Could not reach the Zylu API.');
    expect(controller.employees, isEmpty);
  });

  test('create refreshes the directory and keeps filters intact', () async {
    await controller.load();
    controller.setFilter(EmployeeFilter.active);

    final created = await controller.create(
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

    expect(created.fullName, 'Rahul Jograna');
    expect(repository.lastCreatedDraft?.email, 'rahul@zylu.com');
    expect(controller.employees, hasLength(4));
    expect(controller.filter, EmployeeFilter.active);
    expect(repository.fetchCount, 2);
    expect(controller.isSaving, isFalse);
  });

  test('delete removes the employee and refreshes', () async {
    await controller.load();

    await controller.delete(2);

    expect(repository.lastDeletedId, 2);
    expect(controller.employees.map((e) => e.id), [1, 3]);
    expect(repository.fetchCount, 2);
  });
}
