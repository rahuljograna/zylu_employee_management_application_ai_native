import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/employee.dart';
import 'employee_badges.dart';

enum EmployeeCardAction { view, edit, delete }

class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.icon, required this.label, this.color});

  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: color)),
      ],
    );
  }
}

class EmployeeCard extends StatelessWidget {
  const EmployeeCard({
    super.key,
    required this.employee,
    required this.onTap,
    required this.onAction,
  });

  final Employee employee;
  final VoidCallback onTap;
  final ValueChanged<EmployeeCardAction> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final highlighted = employee.isHighlighted;

    final background = highlighted
        ? (isDark ? AppColors.highlightSurfaceDark : AppColors.highlightSurface)
        : theme.colorScheme.surface;
    final borderColor =
        highlighted ? AppColors.highlight : theme.colorScheme.outlineVariant;

    final meta = [
      employee.employeeCode,
      formatTenure(employee.yearsOfService),
      'Joined ${formatDate(employee.joinedOn)}',
    ].join('  ·  ');

    return Semantics(
      button: true,
      label: [
        employee.fullName,
        employee.designation,
        employee.department,
        if (highlighted) 'Long-serving employee',
      ].join(', '),
      child: Container(
        key: ValueKey('employee-card-${employee.id}'),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: highlighted ? 1.5 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (highlighted)
                    Container(width: 4, color: AppColors.highlight),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          EmployeeAvatar(
                            firstName: employee.firstName,
                            lastName: employee.lastName,
                            seed: employee.id,
                            highlighted: highlighted,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        employee.fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (highlighted) ...[
                                      const SizedBox(width: 8),
                                      TenureBadge(employeeId: employee.id),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${employee.designation} · ${employee.department}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    StatusPill(isActive: employee.isActive),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        meta,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style:
                                            theme.textTheme.labelSmall?.copyWith(
                                          color:
                                              theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<EmployeeCardAction>(
                            tooltip: 'Employee actions',
                            icon: const Icon(Icons.more_vert_rounded, size: 20),
                            onSelected: onAction,
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: EmployeeCardAction.view,
                                child: _MenuRow(
                                  icon: Icons.visibility_outlined,
                                  label: 'View details',
                                ),
                              ),
                              PopupMenuItem(
                                value: EmployeeCardAction.edit,
                                child: _MenuRow(
                                  icon: Icons.edit_outlined,
                                  label: 'Edit',
                                ),
                              ),
                              PopupMenuItem(
                                value: EmployeeCardAction.delete,
                                child: _MenuRow(
                                  icon: Icons.delete_outline_rounded,
                                  label: 'Delete',
                                  color: theme.colorScheme.error,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
