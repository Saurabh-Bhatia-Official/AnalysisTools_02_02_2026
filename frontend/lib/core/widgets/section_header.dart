import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Page/section header with title, subtitle, and optional trailing action widget.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        if (compact && trailing != null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: Theme.of(context).textTheme.bodyMedium),
              ],
              const SizedBox(height: 12),
              trailing!,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.headlineMedium),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 16),
              trailing!,
            ],
          ],
        );
      },
    );
  }
}

/// Pill status badge used for ATS scores, job match percentages, and application statuses.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.color = AppColors.darkGreen,
    this.backgroundColor = AppColors.lightGreen,
    this.icon,
  });

  final String label;
  final Color color;
  final Color backgroundColor;
  final IconData? icon;

  factory StatusBadge.fromStatus(String status) {
    final lower = status.toLowerCase();
    if (lower.contains('offer') ||
        lower.contains('shortlist') ||
        lower.contains('complete') ||
        lower.contains('analyzed')) {
      return StatusBadge(
        label: status,
        color: AppColors.darkGreen,
        backgroundColor: AppColors.lightGreen,
      );
    }
    if (lower.contains('interview') || lower.contains('review')) {
      return StatusBadge(
        label: status,
        color: AppColors.info,
        backgroundColor: AppColors.infoSurface,
      );
    }
    if (lower.contains('pending') || lower.contains('submit')) {
      return StatusBadge(
        label: status,
        color: AppColors.warning,
        backgroundColor: AppColors.warningSurface,
      );
    }
    if (lower.contains('reject') || lower.contains('error')) {
      return StatusBadge(
        label: status,
        color: AppColors.error,
        backgroundColor: AppColors.errorSurface,
      );
    }
    return StatusBadge(label: status);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
