import 'package:flutter/material.dart';
import 'route_illustration.dart';
import 'theme.dart';

class DashboardBanner extends StatelessWidget {
  final String section;
  final String title;
  final String description;
  final Widget? actions;
  final Color color;

  const DashboardBanner(
      {super.key,
      required this.section,
      required this.title,
      required this.description,
      this.actions,
      this.color = AppTheme.mint});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(28)),
        child: LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 600;
          final content =
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: AppTheme.ink, borderRadius: BorderRadius.circular(30)),
              child: Text(section.toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1)),
            ),
            const SizedBox(height: 14),
            Text(title,
                style: const TextStyle(
                    fontSize: 30,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.3,
                    color: AppTheme.ink)),
            const SizedBox(height: 8),
            Text(description,
                style: const TextStyle(
                    fontSize: 15, height: 1.45, color: AppTheme.ink)),
            if (actions != null) ...[const SizedBox(height: 16), actions!],
          ]);
          return wide
              ? Row(children: [
                  Expanded(child: content),
                  const SizedBox(width: 24),
                  const SizedBox(
                      width: 200, height: 150, child: RouteIllustration()),
                ])
              : content;
        }),
      );
}
