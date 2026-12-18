import 'package:flutter/material.dart';
import 'theme.dart';

/// A grid with bounded row heights that remains readable on small screens.
class DashboardGrid extends StatelessWidget {
  final List<Widget> children;
  final double itemHeight;
  final double fourColumnWidth;

  const DashboardGrid({
    super.key,
    required this.children,
    required this.itemHeight,
    this.fourColumnWidth = 760,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= fourColumnWidth
              ? 4
              : constraints.maxWidth >= 260
                  ? 2
                  : 1;
          return GridView.count(
            crossAxisCount: columns,
            mainAxisExtent: MediaQuery.textScalerOf(context).scale(itemHeight),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: children,
          );
        },
      );
}

class DashboardActionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const DashboardActionCard({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: AppTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppTheme.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: LayoutBuilder(builder: (context, constraints) {
              final compact = constraints.maxWidth < 150;
              return Row(children: [
                Container(
                  width: compact ? 30 : 38,
                  height: compact ? 30 : 38,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                SizedBox(width: compact ? 6 : 10),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      )),
                ),
                if (constraints.maxWidth > 210)
                  const Icon(Icons.chevron_right,
                      size: 19, color: AppTheme.textSecondary),
              ]);
            }),
          ),
        ),
      );
}

class DashboardMetricCard extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color color;
  final Color background;

  const DashboardMetricCard({
    super.key,
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.16)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(children: [
              Expanded(
                child: Text('$count',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.ink,
                      fontSize: 27,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                    )),
              ),
              Icon(icon, color: color, size: 23),
            ]),
            const SizedBox(height: 5),
            Text(label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                )),
          ],
        ),
      );
}
