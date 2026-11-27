import 'package:material_ui/material_ui.dart';

import '../data/employee_repository.dart';
import '../models/employee.dart';
import '../state/employee_controller.dart';
import '../widgets/employee_card.dart';
import '../widgets/stats_row.dart';
import '../widgets/status_views.dart';
import 'employee_detail_sheet.dart';
import 'employee_form_screen.dart';

class EmployeeDirectoryScreen extends StatefulWidget {
  const EmployeeDirectoryScreen({super.key, required this.repository});

  final EmployeeRepository repository;

  @override
  State<EmployeeDirectoryScreen> createState() =>
      _EmployeeDirectoryScreenState();
}

class _EmployeeDirectoryScreenState extends State<EmployeeDirectoryScreen> {
  static const String _allDepartments = '__all_departments__';

  late final EmployeeController _controller;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = EmployeeController(repository: widget.repository);
    _controller.load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openForm({Employee? employee}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EmployeeFormScreen(
          controller: _controller,
          employee: employee,
        ),
      ),
    );

    if (saved == true && mounted) {
      _showMessage(
        employee == null
            ? 'Employee added to the directory.'
            : 'Employee updated.',
      );
    }
  }

  Future<void> _openDetails(Employee employee) async {
    final action = await showModalBottomSheet<EmployeeDetailAction>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => EmployeeDetailSheet(employee: employee),
    );

    if (!mounted || action == null) return;

    switch (action) {
      case EmployeeDetailAction.edit:
        await _openForm(employee: employee);
      case EmployeeDetailAction.delete:
        await _confirmDelete(employee);
    }
  }

  Future<void> _confirmDelete(Employee employee) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove employee?'),
        content: Text(
          '${employee.fullName} will be permanently removed from the directory. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await _controller.delete(employee.id);
      _showMessage('${employee.fullName} removed.');
    } on ApiException catch (error) {
      _showMessage(error.message, isError: true);
    }
  }

  void _clearFilters() {
    _searchController.clear();
    _controller.clearFilters();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final theme = Theme.of(context);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? theme.colorScheme.error : null,
        ),
      );
  }

  void _handleCardAction(Employee employee, EmployeeCardAction action) {
    switch (action) {
      case EmployeeCardAction.view:
        _openDetails(employee);
      case EmployeeCardAction.edit:
        _openForm(employee: employee);
      case EmployeeCardAction.delete:
        _confirmDelete(employee);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final theme = Theme.of(context);

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Z',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Zylu People'),
                    Text(
                      'Employee directory',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Refresh',
                onPressed:
                    _controller.isSaving ? null : () => _controller.load(),
                icon: const Icon(Icons.refresh_rounded),
              ),
              const SizedBox(width: 4),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('add-employee-button'),
            onPressed: _controller.isSaving ? null : () => _openForm(),
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: const Text('Add employee'),
          ),
          body: _buildBody(),
        );
      },
    );
  }

  Widget _buildBody() {
    if ((_controller.status == DirectoryStatus.loading ||
            _controller.status == DirectoryStatus.initial) &&
        _controller.employees.isEmpty) {
      return const SkeletonList();
    }

    if (_controller.status == DirectoryStatus.error &&
        _controller.employees.isEmpty) {
      return ErrorState(
        message: _controller.errorMessage ??
            'Make sure the Laravel API is running, then try again.',
        onRetry: () => _controller.load(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _controller.load(showLoading: false),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 1024;
          final maxContent = constraints.maxWidth >= 1024
              ? 1100.0
              : (constraints.maxWidth >= 600
                  ? 720.0
                  : constraints.maxWidth - 32);
          final horizontal =
              ((constraints.maxWidth - maxContent) / 2).clamp(16.0, 64.0);

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(horizontal, 4, horizontal, 0),
                sliver: SliverToBoxAdapter(child: _buildHeader()),
              ),
              if (_controller.visibleEmployees.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmpty(),
                )
              else if (isWide)
                SliverPadding(
                  padding:
                      EdgeInsets.fromLTRB(horizontal, 12, horizontal, 96),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 540,
                      mainAxisExtent: 152,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: _controller.visibleEmployees.length,
                    itemBuilder: (context, index) {
                      final employee = _controller.visibleEmployees[index];
                      return EmployeeCard(
                        employee: employee,
                        onTap: () => _openDetails(employee),
                        onAction: (action) =>
                            _handleCardAction(employee, action),
                      );
                    },
                  ),
                )
              else
                SliverPadding(
                  padding:
                      EdgeInsets.fromLTRB(horizontal, 12, horizontal, 96),
                  sliver: SliverList.builder(
                    itemCount: _controller.visibleEmployees.length,
                    itemBuilder: (context, index) {
                      final employee = _controller.visibleEmployees[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: EmployeeCard(
                          employee: employee,
                          onTap: () => _openDetails(employee),
                          onAction: (action) =>
                              _handleCardAction(employee, action),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    final theme = Theme.of(context);
    final visible = _controller.visibleEmployees;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_controller.status == DirectoryStatus.error) ...[
          InlineErrorBanner(
            message: _controller.errorMessage ?? 'Could not refresh employees.',
            onRetry: () => _controller.load(),
          ),
          const SizedBox(height: 12),
        ],
        StatsRow(stats: _controller.stats),
        const SizedBox(height: 16),
        TextField(
          key: const Key('search-field'),
          controller: _searchController,
          onChanged: _controller.setSearch,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search by name, email, code, department…',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _controller.searchQuery.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      _controller.setSearch('');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _filterChip(
              label: 'All',
              filter: EmployeeFilter.all,
              key: const Key('filter-all'),
            ),
            _filterChip(
              label: 'Active',
              filter: EmployeeFilter.active,
              key: const Key('filter-active'),
            ),
            _filterChip(
              label: 'Inactive',
              filter: EmployeeFilter.inactive,
              key: const Key('filter-inactive'),
            ),
            _filterChip(
              label: '5+ yrs',
              filter: EmployeeFilter.longTenure,
              key: const Key('filter-long-tenure'),
            ),
            PopupMenuButton<String>(
              tooltip: 'Filter by department',
              onSelected: (value) => _controller.setDepartment(
                value == _allDepartments ? null : value,
              ),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: _allDepartments,
                  child: Text('All departments'),
                ),
                for (final department in _controller.departments)
                  PopupMenuItem(value: department, child: Text(department)),
              ],
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _controller.departmentFilter == null
                      ? theme.colorScheme.surface
                      : theme.colorScheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _controller.departmentFilter == null
                        ? theme.colorScheme.outlineVariant
                        : theme.colorScheme.primary,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.apartment_rounded,
                      size: 16,
                      color: _controller.departmentFilter == null
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _controller.departmentFilter ?? 'All departments',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: _controller.departmentFilter == null
                            ? theme.colorScheme.onSurfaceVariant
                            : theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.arrow_drop_down_rounded, size: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Text(
                _controller.hasActiveFilters
                    ? 'Showing ${visible.length} of ${_controller.employees.length} employees'
                    : '${_controller.employees.length} employees',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (_controller.hasActiveFilters)
              TextButton.icon(
                key: const Key('clear-filters'),
                onPressed: _clearFilters,
                icon: const Icon(Icons.filter_alt_off_outlined, size: 16),
                label: const Text('Clear'),
              ),
          ],
        ),
      ],
    );
  }

  Widget _filterChip({
    required String label,
    required EmployeeFilter filter,
    required Key key,
  }) {
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: _controller.filter == filter,
      showCheckmark: false,
      onSelected: (_) => _controller.setFilter(filter),
    );
  }

  Widget _buildEmpty() {
    if (!_controller.hasAnyEmployees) {
      return EmptyState(
        key: const Key('empty-state'),
        icon: Icons.person_add_alt_1_rounded,
        title: 'No employees yet',
        message: 'Add your first team member to get the directory started.',
        actionLabel: 'Add employee',
        onAction: () => _openForm(),
      );
    }

    return EmptyState(
      key: const Key('no-matches'),
      icon: Icons.search_off_rounded,
      title: 'No matches',
      message: 'Try a different search term or clear the filters.',
      actionLabel: 'Clear filters',
      onAction: _clearFilters,
    );
  }
}
