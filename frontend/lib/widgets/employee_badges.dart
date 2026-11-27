import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/formatters.dart';

class EmployeeAvatar extends StatelessWidget {
  const EmployeeAvatar({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.seed,
    this.highlighted = false,
    this.radius = 24,
  });

  final String firstName;
  final String lastName;
  final int seed;
  final bool highlighted;
  final double radius;

  static const List<Color> _palette = [
    Color(0xFF0E7A4A),
    Color(0xFF1E5AA8),
    Color(0xFF7C3AED),
    Color(0xFFB45309),
    Color(0xFF0F766E),
    Color(0xFFBE123C),
  ];

  @override
  Widget build(BuildContext context) {
    final color = highlighted
        ? AppColors.highlight
        : _palette[seed.abs() % _palette.length];

    return Container(
      padding: EdgeInsets.all(highlighted ? 2 : 0),
      decoration: highlighted
          ? const BoxDecoration(
              shape: BoxShape.circle,
              border: Border.fromBorderSide(
                BorderSide(color: AppColors.highlight, width: 2),
              ),
            )
          : null,
      child: CircleAvatar(
        radius: radius,
        backgroundColor: color,
        child: Text(
          employeeInitials(firstName, lastName),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: radius * 0.68,
          ),
        ),
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.highlight : AppColors.inactive;
    final label = isActive ? 'Active' : 'Inactive';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

/// Shown only for employees flagged `is_highlighted` by the API.
class TenureBadge extends StatelessWidget {
  const TenureBadge({super.key, this.employeeId});

  final int? employeeId;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground =
        isDark ? const Color(0xFF8FE3AE) : AppColors.highlightText;

    return Container(
      key: employeeId == null ? null : ValueKey('tenure-badge-$employeeId'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.highlight.withValues(alpha: isDark ? 0.24 : 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.highlight.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.workspace_premium_rounded, size: 13, color: foreground),
          const SizedBox(width: 4),
          Text(
            '5+ years',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
