import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  const SectionHeader(
      {super.key, required this.title, this.subtitle, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, color: AppTheme.accentOrange, size: 16),
      const SizedBox(width: 8),
      Text(title, style: const TextStyle(
          color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
      if (subtitle != null) ...[
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppTheme.accentOrange.withAlpha(26),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppTheme.accentOrange.withAlpha(51)),
          ),
          child: Text(subtitle!, style: const TextStyle(
              color: AppTheme.accentOrange, fontSize: 11, fontWeight: FontWeight.w600)),
        ),
      ],
    ]);
  }
}
