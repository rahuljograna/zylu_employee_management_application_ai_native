import 'package:material_ui/material_ui.dart';

import '../core/formatters.dart';
import '../data/employee_repository.dart';
import '../models/employee.dart';
import '../state/employee_controller.dart';

class EmployeeFormScreen extends StatefulWidget {
  const EmployeeFormScreen({
    super.key,
    required this.controller,
    this.employee,
  });

  final EmployeeController controller;
  final Employee? employee;

  bool get isEditing => employee != null;

  @override
  State<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends State<EmployeeFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _designation;
  late final TextEditingController _joinedOn;

  late String _department;
  late String _status;
  late DateTime _joinedDate;

  bool _saving = false;
  Map<String, String> _serverErrors = const {};
  String? _generalError;

  @override
  void initState() {
    super.initState();
    final employee = widget.employee;

    _firstName = TextEditingController(text: employee?.firstName ?? '');
    _lastName = TextEditingController(text: employee?.lastName ?? '');
    _email = TextEditingController(text: employee?.email ?? '');
    _phone = TextEditingController(text: employee?.phone ?? '');
    _designation = TextEditingController(text: employee?.designation ?? '');
    _joinedDate = employee?.joinedOn ?? DateTime.now();
    _joinedOn = TextEditingController(text: formatDate(_joinedDate));
    _department = employee?.department ?? EmployeeDepartments.all.first;
    _status = employee?.status ?? EmployeeStatus.active;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _phone.dispose();
    _designation.dispose();
    _joinedOn.dispose();
    super.dispose();
  }

  List<String> get _departments {
    final fromApi = widget.controller.departments;
    return fromApi.isEmpty ? EmployeeDepartments.all : fromApi;
  }

  Future<void> _pickJoinedDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _joinedDate.isAfter(now) ? now : _joinedDate,
      firstDate: DateTime(1980),
      lastDate: now,
      helpText: 'Select joining date',
    );

    if (picked == null) return;

    setState(() {
      _joinedDate = picked;
      _joinedOn.text = formatDate(picked);
      _serverErrors = {..._serverErrors}..remove('joined_on');
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _serverErrors = const {};
      _generalError = null;
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final draft = EmployeeDraft(
      firstName: _firstName.text,
      lastName: _lastName.text,
      email: _email.text,
      phone: _phone.text,
      department: _department,
      designation: _designation.text,
      joinedOn: _joinedDate,
      status: _status,
    );

    try {
      if (widget.isEditing) {
        await widget.controller.update(widget.employee!.id, draft);
      } else {
        await widget.controller.create(draft);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _serverErrors = error.fieldErrors;
        _generalError =
            error.fieldErrors.isEmpty ? error.message : null;
      });

      if (error.fieldErrors.isNotEmpty) {
        _formKey.currentState!.validate();
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _generalError = 'Could not save the employee. Please try again.';
      });
    }
  }

  String? _required(String? value, String field, String label) {
    final server = _serverErrors[field];
    if (server != null) return server;
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  String? _emailValidator(String? value) {
    final required = _required(value, 'email', 'Email');
    if (required != null) return required;

    final email = value!.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _phoneValidator(String? value) {
    final server = _serverErrors['phone'];
    if (server != null) return server;

    final phone = value?.trim() ?? '';
    if (phone.isNotEmpty &&
        !RegExp(r'^[0-9+()\-\s]+$').hasMatch(phone)) {
      return 'Only digits, spaces, +, -, and parentheses';
    }
    return null;
  }

  void _clearServerError(String field) {
    if (!_serverErrors.containsKey(field)) return;
    setState(() {
      _serverErrors = {..._serverErrors}..remove(field);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit employee' : 'Add employee'),
      ),
      body: Center(
        child: SizedBox(
          width: 680,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _CodeBanner(employee: widget.employee),
                if (_generalError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          size: 18,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _generalError!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _firstName,
                        enabled: !_saving,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        decoration:
                            const InputDecoration(labelText: 'First name'),
                        onChanged: (_) => _clearServerError('first_name'),
                        validator: (value) =>
                            _required(value, 'first_name', 'First name'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _lastName,
                        enabled: !_saving,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        decoration:
                            const InputDecoration(labelText: 'Last name'),
                        onChanged: (_) => _clearServerError('last_name'),
                        validator: (value) =>
                            _required(value, 'last_name', 'Last name'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _email,
                  enabled: !_saving,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  onChanged: (_) => _clearServerError('email'),
                  validator: _emailValidator,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phone,
                  enabled: !_saving,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Phone (optional)',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  onChanged: (_) => _clearServerError('phone'),
                  validator: _phoneValidator,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _department,
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    prefixIcon: Icon(Icons.apartment_rounded),
                  ),
                  items: [
                    for (final department in _departments)
                      DropdownMenuItem(
                        value: department,
                        child: Text(department),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value == null) return;
                          setState(() => _department = value);
                          _clearServerError('department');
                        },
                  validator: (value) =>
                      _required(value, 'department', 'Department'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _designation,
                  enabled: !_saving,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Designation',
                    prefixIcon: Icon(Icons.work_outline_rounded),
                  ),
                  onChanged: (_) => _clearServerError('designation'),
                  validator: (value) =>
                      _required(value, 'designation', 'Designation'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _joinedOn,
                  readOnly: true,
                  enabled: !_saving,
                  onTap: _pickJoinedDate,
                  decoration: const InputDecoration(
                    labelText: 'Joined on',
                    prefixIcon: Icon(Icons.event_outlined),
                    suffixIcon: Icon(Icons.calendar_month_rounded),
                  ),
                  validator: (_) => _serverErrors['joined_on'],
                ),
                const SizedBox(height: 18),
                Text(
                  'Status',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: EmployeeStatus.active,
                      label: Text('Active'),
                      icon: Icon(Icons.check_circle_outline_rounded),
                    ),
                    ButtonSegment(
                      value: EmployeeStatus.inactive,
                      label: Text('Inactive'),
                      icon: Icon(Icons.pause_circle_outline_rounded),
                    ),
                  ],
                  selected: {_status},
                  onSelectionChanged: _saving
                      ? null
                      : (selection) =>
                          setState(() => _status = selection.first),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                key: const Key('save-employee-button'),
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: theme.colorScheme.onPrimary,
                        ),
                      )
                    : Text(
                        widget.isEditing
                            ? 'Save changes'
                            : 'Add to directory',
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CodeBanner extends StatelessWidget {
  const _CodeBanner({this.employee});

  final Employee? employee;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final editing = employee != null;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            editing ? Icons.badge_outlined : Icons.auto_awesome_rounded,
            size: 18,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              editing
                  ? 'Employee code ${employee!.employeeCode} · assigned by Zylu'
                  : 'Employee code is generated automatically when you save.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
