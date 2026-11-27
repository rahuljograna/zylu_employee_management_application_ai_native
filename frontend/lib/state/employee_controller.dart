import 'package:flutter/foundation.dart';

import '../data/employee_repository.dart';
import '../models/employee.dart';

enum DirectoryStatus { initial, loading, ready, error }

enum EmployeeFilter { all, active, inactive, longTenure }

class EmployeeController extends ChangeNotifier {
  EmployeeController({required this.repository});

  final EmployeeRepository repository;

  DirectoryStatus _status = DirectoryStatus.initial;
  String? _errorMessage;
  List<Employee> _employees = const [];
  EmployeeStats _stats = EmployeeStats.empty;
  List<String> _departments = const [];
  String _search = '';
  EmployeeFilter _filter = EmployeeFilter.all;
  String? _department;
  bool _saving = false;

  DirectoryStatus get status => _status;
  String? get errorMessage => _errorMessage;
  List<Employee> get employees => _employees;
  EmployeeStats get stats => _stats;
  List<String> get departments => _departments;
  String get searchQuery => _search;
  EmployeeFilter get filter => _filter;
  String? get departmentFilter => _department;
  bool get isSaving => _saving;

  bool get hasActiveFilters =>
      _search.trim().isNotEmpty ||
      _filter != EmployeeFilter.all ||
      _department != null;

  /// The list currently visible after applying local search and filters.
  /// The API supports the same filters, but filtering the already-loaded set
  /// keeps search instantaneous; `is_highlighted` is always server-owned.
  List<Employee> get visibleEmployees =>
      _employees.where(_matches).toList(growable: false);

  bool get hasAnyEmployees => _employees.isNotEmpty;

  Future<void> load({bool showLoading = true}) async {
    if (showLoading) {
      _status = DirectoryStatus.loading;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final directory = await repository.fetchEmployees();
      _employees = directory.employees;
      _stats = directory.stats;
      _departments = directory.departments.isEmpty
          ? EmployeeDepartments.all
          : directory.departments;
      _status = DirectoryStatus.ready;
      _errorMessage = null;
    } on ApiException catch (error) {
      _status = DirectoryStatus.error;
      _errorMessage = error.message;
    } catch (_) {
      _status = DirectoryStatus.error;
      _errorMessage = 'Something went wrong while loading employees.';
    }

    notifyListeners();
  }

  void setSearch(String value) {
    if (_search == value) return;
    _search = value;
    notifyListeners();
  }

  void setFilter(EmployeeFilter value) {
    if (_filter == value) return;
    _filter = value;
    notifyListeners();
  }

  void setDepartment(String? value) {
    if (_department == value) return;
    _department = value;
    notifyListeners();
  }

  void clearFilters() {
    if (!hasActiveFilters) return;
    _search = '';
    _filter = EmployeeFilter.all;
    _department = null;
    notifyListeners();
  }

  Future<Employee> create(EmployeeDraft draft) async {
    _setSaving(true);
    try {
      final employee = await repository.createEmployee(draft);
      await load(showLoading: false);
      return employee;
    } finally {
      _setSaving(false);
    }
  }

  Future<Employee> update(int id, EmployeeDraft draft) async {
    _setSaving(true);
    try {
      final employee = await repository.updateEmployee(id, draft);
      await load(showLoading: false);
      return employee;
    } finally {
      _setSaving(false);
    }
  }

  Future<void> delete(int id) async {
    _setSaving(true);
    try {
      await repository.deleteEmployee(id);
      await load(showLoading: false);
    } finally {
      _setSaving(false);
    }
  }

  void _setSaving(bool value) {
    _saving = value;
    notifyListeners();
  }

  bool _matches(Employee employee) {
    final query = _search.trim().toLowerCase();

    if (query.isNotEmpty) {
      final haystack = [
        employee.fullName,
        employee.email,
        employee.employeeCode,
        employee.department,
        employee.designation,
      ].join(' ').toLowerCase();

      if (!haystack.contains(query)) return false;
    }

    final statusMatches = switch (_filter) {
      EmployeeFilter.all => true,
      EmployeeFilter.active => employee.isActive,
      EmployeeFilter.inactive => !employee.isActive,
      EmployeeFilter.longTenure => employee.isHighlighted,
    };

    if (!statusMatches) return false;

    if (_department != null && employee.department != _department) {
      return false;
    }

    return true;
  }

  @override
  void dispose() {
    // The repository may be shared with other screens; the owner closes it.
    super.dispose();
  }
}
