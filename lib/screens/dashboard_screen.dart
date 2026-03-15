import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/connection_banner.dart';
import '../widgets/section_header.dart';
import '../widgets/status_badge.dart';
import '../widgets/maintenance_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(builder: (ctx, state, _) {
      return Scaffold(
        backgroundColor: AppTheme.primaryBg,
        body: CustomScrollView(slivers: [
          _appBar(state),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverList(delegate: SliverChildListDelegate([
              const SizedBox(height: 8),
              ConnectionBanner(
                  state: state,
                  onConnect: () => state.connect(ctx)),
              const SizedBox(height: 20),
              _statusRow(state),
              const SizedBox(height: 20),
              _gruCard(state),
              const SizedBox(height: 20),
              _quickScan(ctx, state),
              const SizedBox(height: 20),
              const SectionHeader(
                  title: 'Predictive Maintenance',
                  subtitle: 'GRU Network Analysis',
                  icon: Icons.auto_graph_rounded),
              const SizedBox(height: 12),
              if (!state.hasScanned)
                _blankMaintenance()
              else
                ...state.maintenanceItems.map((m) => MaintenanceCard(item: m)),
            ])),
          ),
        ]),
      );
    });
  }

  SliverAppBar _appBar(AppState state) {
    return SliverAppBar(
      floating: true, snap: true,
      backgroundColor: AppTheme.primaryBg,
      expandedHeight: 80,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        title: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppTheme.accentOrange, Color(0xFFFF9F1A)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.two_wheeler_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          const Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('MotoScan AI', style: TextStyle(
                color: AppTheme.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
            Text('OBD-II Diagnostic System', style: TextStyle(
                color: AppTheme.textSecondary, fontSize: 10)),
          ]),
        ]),
      ),
    );
  }

  Widget _statusRow(AppState state) {
    final crit = state.activeDTCs.where((d) => d.severity == FaultSeverity.critical).length;
    final over = state.maintenanceItems.where((m) => m.status == MaintenanceStatus.overdue).length;
    final due  = state.maintenanceItems.where((m) => m.status == MaintenanceStatus.due).length;
    return Row(children: [
      Expanded(child: StatusBadge(
        label: 'Active DTCs',
        value: !state.scanCompleted && state.activeDTCs.isEmpty ? '—' : state.activeDTCs.length.toString(),
        icon: Icons.error_outline_rounded,
        color: state.activeDTCs.isEmpty ? AppTheme.accentGreen : AppTheme.criticalColor,
      )),
      const SizedBox(width: 10),
      Expanded(child: StatusBadge(
        label: 'Critical Faults',
        value: !state.hasScanned ? '—' : crit.toString(),
        icon: Icons.warning_rounded,
        color: crit > 0 ? AppTheme.criticalColor : AppTheme.accentGreen,
      )),
      const SizedBox(width: 10),
      Expanded(child: StatusBadge(
        label: 'Maintenance',
        value: !state.hasScanned ? '—' : '${over + due}',
        icon: Icons.build_circle_outlined,
        color: (over + due) > 0 ? AppTheme.moderateColor : AppTheme.accentGreen,
      )),
    ]);
  }

  Widget _gruCard(AppState state) {
    final p    = state.maintenanceProb;
    final risk = state.maintenanceRisk ?? 'LOW';
    final riskColor = risk == 'HIGH'   ? AppTheme.criticalColor
                    : risk == 'MEDIUM' ? AppTheme.moderateColor
                    : AppTheme.accentGreen;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.psychology_rounded, color: AppTheme.accentBlue, size: 15),
            const SizedBox(width: 6),
            const Text('GRU Predictive Model',
                style: TextStyle(color: AppTheme.accentBlue,
                    fontSize: 13, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          Text(
            state.isConnected
                ? (p != null ? 'Maintenance probability: ${(p * 100).round()}%' : 'Initializing...')
                : 'Connect ELM327 to enable prediction',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ])),
        if (state.isConnected && p != null) ...[
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: riskColor.withAlpha(26),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: riskColor.withAlpha(77)),
            ),
            child: Text(risk, style: TextStyle(
                color: riskColor, fontSize: 14, fontWeight: FontWeight.w800)),
          ),
        ],
      ]),
    );
  }

  Widget _quickScan(BuildContext ctx, AppState state) {
    final can = state.isConnected && !state.isScanning;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHeader(title: 'Quick Actions', icon: Icons.flash_on_rounded),
      const SizedBox(height: 12),
      GestureDetector(
        onTap: state.isScanning ? null : () async {
          if (!state.isConnected) {
            ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
              content: Text('Connect to your ELM327 first.'),
              behavior: SnackBarBehavior.floating,
            ));
            return;
          }
          await state.startScan();
          if (ctx.mounted) {
            ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
              content: Text('Scan complete — ${state.activeDTCs.length} DTC(s) found'),
              backgroundColor: AppTheme.cardBg,
              behavior: SnackBarBehavior.floating,
            ));
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: (!can) ? AppTheme.textMuted.withAlpha(26) : AppTheme.accentOrange.withAlpha(26),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: (!can) ? AppTheme.textMuted.withAlpha(77) : AppTheme.accentOrange.withAlpha(102)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (state.isScanning)
              const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentOrange))
            else
              Icon(Icons.qr_code_scanner_rounded,
                  color: can ? AppTheme.accentOrange : AppTheme.textMuted, size: 20),
            const SizedBox(width: 10),
            Text(
              state.isScanning ? 'Scanning...'
                  : state.isConnected ? 'Start Scan'
                  : 'Connect ELM327 to Scan',
              style: TextStyle(
                color: state.isScanning ? AppTheme.textSecondary
                    : can ? AppTheme.accentOrange : AppTheme.textMuted,
                fontSize: 15, fontWeight: FontWeight.w700,
              ),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _blankMaintenance() => Container(
    padding: const EdgeInsets.symmetric(vertical: 36),
    decoration: BoxDecoration(
        color: AppTheme.cardBg, borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.cardBorder)),
    child: const Column(children: [
      Icon(Icons.auto_graph_outlined, color: AppTheme.textMuted, size: 40),
      SizedBox(height: 12),
      Text('No data yet', style: TextStyle(
          color: AppTheme.textSecondary, fontSize: 14, fontWeight: FontWeight.w600)),
      SizedBox(height: 4),
      Text('Run a scan to generate predictive\nmaintenance suggestions.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.textMuted, fontSize: 12, height: 1.5)),
    ]),
  );
}
