import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';
import '../models/employee.dart';
import '../widgets/employee_badges.dart';

enum EmployeeDetailAction { edit, delete }

class EmployeeDetailSheet extends StatelessWidget {
  const EmployeeDetailSheet({super.key, required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlighted = employee.isHighlighted;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EmployeeAvatar(
                firstName: employee.firstName,
                lastName: employee.lastName,
                seed: employee.id,
                highlighted: highlighted,
                radius: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.fullName,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${employee.designation} · ${employee.department}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              StatusPill(isActive: employee.isActive),
            ],
          ),
          if (highlighted) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.dark
                    ? AppColors.highlightSurfaceDark
                    : AppColors.highlightSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.highlight.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.workspace_premium_rounded,
                    color: AppColors.highlight,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Long-serving employee — more than 5 years with Zylu.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.brightness == Brightness.dark
                            ? const Color(0xFF9BE7B8)
                            : AppColors.highlightText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          _DetailRow(
            icon: Icons.badge_outlined,
            label: 'Employee code',
            value: employee.employeeCode,
          ),
          _DetailRow(
            icon: Icons.mail_outline_rounded,
            label: 'Email',
            value: employee.email,
          ),
          _DetailRow(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: employee.phone?.isNotEmpty == true ? employee.phone! : '—',
          ),
          _DetailRow(
            icon: Icons.apartment_rounded,
            label: 'Department',
            value: employee.department,
          ),
          _DetailRow(
            icon: Icons.work_outline_rounded,
            label: 'Designation',
            value: employee.designation,
          ),
          _DetailRow(
            icon: Icons.event_outlined,
            label: 'Joined on',
            value: formatDate(employee.joinedOn),
          ),
          _DetailRow(
            icon: Icons.timelapse_rounded,
            label: 'Tenure',
            value: formatTenure(employee.yearsOfService),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('detail-edit-button'),
                  onPressed: () => Navigator.of(context)
                      .pop(EmployeeDetailAction.edit),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  key: const Key('detail-delete-button'),
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        theme.colorScheme.errorContainer.withValues(alpha: 0.6),
                    foregroundColor: theme.colorScheme.error,
                  ),
                  onPressed: () => Navigator.of(context)
                      .pop(EmployeeDetailAction.delete),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
