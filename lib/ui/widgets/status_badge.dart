import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

abstract final class StatusStyle {
  static Color colorForStatus(String status) {
    switch (status) {
      case 'confirmed':
        return AppColors.confirmed;
      case 'completed':
        return AppColors.completed;
      case 'tentative':
        return AppColors.tentative;
      case 'ongoing':
        return AppColors.ongoing;
      case 'upcoming':
        return AppColors.upcoming;
      case 'postponed':
        return AppColors.postponed;
      case 'cancelled':
        return AppColors.cancelled;
      case 'dateAwaited':
      default:
        return AppColors.dateAwaited;
    }
  }

  static Color colorForPriority(String priority) {
    switch (priority) {
      case 'critical':
        return AppColors.cancelled;
      case 'high':
        return AppColors.gold;
      case 'medium':
        return AppColors.electricViolet;
      case 'low':
      default:
        return AppColors.mutedGrey;
    }
  }

  static Color colorForAvailability(String avail) {
    switch (avail) {
      case 'savedOffline':
      case 'localFile':
        return AppColors.confirmed;
      case 'onlineLink':
        return AppColors.ongoing;
      case 'unavailable':
      default:
        return AppColors.cancelled;
    }
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.compact = false,
    this.forceDark,
  });

  factory StatusBadge.examStatus(
    String status,
    AppLocalizations l10n, {
    bool compact = false,
    bool? forceDark,
  }) {
    return StatusBadge(
      label: l10n.statusLabel(status),
      color: StatusStyle.colorForStatus(status),
      compact: compact,
      forceDark: forceDark,
    );
  }

  factory StatusBadge.availability(
    String availability,
    AppLocalizations l10n, {
    bool compact = true,
    bool? forceDark,
  }) {
    final IconData ic;
    switch (availability) {
      case 'savedOffline':
      case 'localFile':
        ic = Icons.offline_pin_rounded;
        break;
      case 'onlineLink':
        ic = Icons.public_rounded;
        break;
      default:
        ic = Icons.warning_amber_rounded;
    }
    return StatusBadge(
      label: l10n.availabilityLabel(availability),
      color: StatusStyle.colorForAvailability(availability),
      icon: ic,
      compact: compact,
      forceDark: forceDark,
    );
  }

  final String label;
  final Color color;
  final IconData? icon;
  final bool compact;
  final bool? forceDark;

  @override
  Widget build(BuildContext context) {
    final isDark = forceDark ?? context.isDark;
    final fgColor = !isDark
        ? Color.lerp(
            color,
            AppColors.lightTextPrimary,
            color.computeLuminance() > 0.35 ? 0.58 : 0.42,
          )!
        : color;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 4.5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.55 : 0.45),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 11 : 13, color: fgColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: compact ? 10.5 : 11.5,
                fontWeight: FontWeight.w700,
                color: fgColor,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
