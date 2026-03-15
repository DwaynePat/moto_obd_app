import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class MaintenanceCard extends StatelessWidget {
  final MaintenanceItem item;
  const MaintenanceCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final color = item.status.color;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (item.status == MaintenanceStatus.overdue ||
                  item.status == MaintenanceStatus.due)
              ? color.withAlpha(77)
              : AppTheme.cardBorder,
        ),
      ),
      child: Row(children: [
        Container(
          width: 42, height: 42,
          decoration: BoxDecoration(
            color: color.withAlpha(26),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withAlpha(64)),
          ),
          child: Icon(item.icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(item.name, style: const TextStyle(
                color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: color.withAlpha(26), borderRadius: BorderRadius.circular(6)),
              child: Text(item.status.label,
                  style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            item.dueInKm < 0
                ? '${item.dueInKm.abs()} km overdue'
                : '${item.dueInKm} km remaining',
            style: TextStyle(
                color: item.dueInKm < 0 ? AppTheme.criticalColor : AppTheme.textSecondary,
                fontSize: 12),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                    value: item.healthPercent / 100,
                    backgroundColor: AppTheme.cardBorder,
                    color: color, minHeight: 4),
              ),
            ),
            const SizedBox(width: 8),
            Text('${item.healthPercent}%',
                style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          Text(item.gruPrediction,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 11, height: 1.4)),
        ])),
      ]),
    );
  }
}
