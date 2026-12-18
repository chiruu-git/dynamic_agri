import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/route_illustration.dart';

/// Responsive layout shared by the sign-in and registration screens.
class AuthFrame extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final Widget footer;
  final bool centerPanels;

  const AuthFrame(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.child,
      required this.footer,
      this.centerPanels = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return SingleChildScrollView(
            padding:
                EdgeInsets.symmetric(horizontal: wide ? 32 : 20, vertical: 24),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 1120 : 560),
                child: wide
                    ? Row(
                        crossAxisAlignment: centerPanels
                            ? CrossAxisAlignment.center
                            : CrossAxisAlignment.start,
                        children: [
                            const Expanded(child: _BrandPanel()),
                            const SizedBox(width: 48),
                            Expanded(
                                child: _FormPanel(
                                    title: title,
                                    subtitle: subtitle,
                                    footer: footer,
                                    child: child)),
                          ])
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                            const BrandMark(),
                            const SizedBox(height: 24),
                            _FormPanel(
                                title: title,
                                subtitle: subtitle,
                                footer: footer,
                                child: child),
                          ]),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: AppTheme.ink, borderRadius: BorderRadius.circular(15)),
            child:
                const Icon(Icons.agriculture, color: AppTheme.mint, size: 25)),
        const SizedBox(width: 10),
        const Text('AgriMove',
            style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.2,
                color: AppTheme.ink)),
      ]);
}

class _FormPanel extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;
  final Widget footer;
  const _FormPanel(
      {required this.title,
      required this.subtitle,
      required this.child,
      required this.footer});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppTheme.border)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 32,
                          height: 1.12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.5,
                          color: AppTheme.ink)),
                  const SizedBox(height: 8),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 15,
                          height: 1.45,
                          color: AppTheme.textSecondary)),
                  const SizedBox(height: 24),
                  child,
                ]),
          ),
          const SizedBox(height: 12),
          footer,
        ],
      );
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
            color: AppTheme.mint, borderRadius: BorderRadius.circular(32)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const BrandMark(),
          const SizedBox(height: 40),
          const Text('Farm to market,\nconnected.',
              style: TextStyle(
                  fontSize: 42,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -2.5,
                  color: AppTheme.ink)),
          const SizedBox(height: 14),
          const Text(
              'Plan agricultural transport and track deliveries in one place.',
              style:
                  TextStyle(fontSize: 16, height: 1.45, color: AppTheme.ink)),
          const SizedBox(height: 24),
          const AspectRatio(aspectRatio: 1.55, child: RouteIllustration()),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
                color: AppTheme.ink, borderRadius: BorderRadius.circular(18)),
            child: const Row(children: [
              Icon(Icons.eco_outlined, color: AppTheme.mint),
              SizedBox(width: 10),
              Expanded(
                  child: Text('Agricultural transport network',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600))),
            ]),
          ),
        ]),
      );
}

class AuthNotice extends StatelessWidget {
  final String message;
  final VoidCallback? onContinue;
  const AuthNotice({super.key, required this.message, this.onContinue});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFFFFEFEA),
            borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline, color: Color(0xFF853D29), size: 20),
            const SizedBox(width: 10),
            Expanded(
                child: Text(message,
                    style: const TextStyle(
                        color: Color(0xFF713522), height: 1.4))),
          ]),
          if (onContinue != null)
            TextButton(
                onPressed: onContinue,
                child: const Text('Continue to verification')),
        ]),
      );
}
