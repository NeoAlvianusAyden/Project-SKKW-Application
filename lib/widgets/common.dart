import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/report.dart';

class Pill extends StatelessWidget {
  const Pill({super.key, required this.label, required this.bg, required this.fg, this.icon});
  final String label;
  final Color bg;
  final Color fg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
        Text(label, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class RiskPill extends StatelessWidget {
  const RiskPill({super.key, required this.score});
  final int score;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = SkkwColors.riskPill(score);
    return Pill(label: SkkwColors.riskLabel(score), bg: bg, fg: fg);
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});
  final String? status;

  @override
  Widget build(BuildContext context) {
    final s = ReportStatus.from(status);
    return Pill(label: s.label, bg: s.bg, fg: s.fg);
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 24, 4, 12),
      child: Row(children: [
        Expanded(
          child: Text(text.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: SkkwColors.inkMuted)),
        ),
        ?trailing,
      ]),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.cloud_off_outlined, size: 40, color: SkkwColors.inkMuted),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center, style: const TextStyle(color: SkkwColors.inkMuted)),
        if (onRetry != null) ...[
          const SizedBox(height: 12),
          TextButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Coba lagi')),
        ],
      ]),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.icon, required this.title, this.subtitle});
  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(children: [
        Icon(icon, size: 44, color: SkkwColors.line),
        const SizedBox(height: 12),
        Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ]),
    );
  }
}

/// Kotak ikon persegi membulat untuk kartu/daftar
class IconBox extends StatelessWidget {
  const IconBox({super.key, required this.icon, this.bg = SkkwColors.navy100, this.fg = SkkwColors.navy700, this.size = 44});
  final IconData icon;
  final Color bg;
  final Color fg;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: fg, size: size * 0.5),
      );
}
