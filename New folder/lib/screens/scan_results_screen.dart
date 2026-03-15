import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/section_header.dart';

class ScanResultsScreen extends StatefulWidget {
  const ScanResultsScreen({super.key});
  @override State<ScanResultsScreen> createState() => _ScanResultsScreenState();
}

class _ScanResultsScreenState extends State<ScanResultsScreen> {
  String? _expanded;

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(builder: (ctx, state, _) {
      return Scaffold(
        backgroundColor: AppTheme.primaryBg,
        appBar: AppBar(
          backgroundColor: AppTheme.primaryBg,
          title: const Text('Scan', style: TextStyle(color: AppTheme.textPrimary)),
        ),
        body: state.isScanning     ? _scanning()
            : !state.scanCompleted ? _idle()
            : state.activeDTCs.isEmpty ? _allClear()
            : _results(state),
        bottomNavigationBar: _bottomBar(ctx, state),
      );
    });
  }

  Widget _bottomBar(BuildContext ctx, AppState state) {
    final can = state.isConnected && !state.isScanning;
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceDark,
        border: Border(top: BorderSide(color: AppTheme.cardBorder)),
      ),
      child: GestureDetector(
        onTap: state.isScanning ? null : () {
          if (!state.isConnected) {
            ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
              content: Text('Connect to your ELM327 first.'),
              behavior: SnackBarBehavior.floating,
            ));
            return;
          }
          state.startScan();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: can ? const LinearGradient(
                colors: [AppTheme.accentOrange, Color(0xFFFF9F1A)],
                begin: Alignment.centerLeft, end: Alignment.centerRight) : null,
            color: can ? null : AppTheme.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: can ? null : Border.all(color: AppTheme.cardBorder),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (state.isScanning)
              const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentOrange))
            else
              Icon(Icons.qr_code_scanner_rounded,
                  color: can ? Colors.white : AppTheme.textMuted, size: 20),
            const SizedBox(width: 10),
            Text(
              state.isScanning ? 'Scanning...'
                  : state.isConnected ? 'Start Scan'
                  : 'Connect ELM327 to Scan',
              style: TextStyle(
                color: state.isScanning ? AppTheme.textSecondary
                    : can ? Colors.white : AppTheme.textMuted,
                fontSize: 16, fontWeight: FontWeight.w700,
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _scanning() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Stack(alignment: Alignment.center, children: [
        SizedBox(width: 120, height: 120,
            child: CircularProgressIndicator(strokeWidth: 3,
                color: AppTheme.accentOrange.withAlpha(77))),
        const SizedBox(width: 100, height: 100,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentOrange)),
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            color: AppTheme.accentOrange.withAlpha(26), shape: BoxShape.circle,
            border: Border.all(color: AppTheme.accentOrange.withAlpha(102), width: 1.5),
          ),
          child: const Icon(Icons.search_rounded, color: AppTheme.accentOrange, size: 32),
        ),
      ]),
      const SizedBox(height: 28),
      const Text('Scanning OBD-II Port', style: TextStyle(
          color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      const Text('RF & GRU models analyzing sensor data...',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
      const SizedBox(height: 32),
      _step('Connecting to ECU', true),
      _step('Reading DTCs', true),
      _step('Random Forest Classification', false),
      _step('GRU Trend Analysis', false),
      _step('NLP Repair Generation', false),
    ]),
  );

  Widget _step(String label, bool done) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(width: 18, height: 18,
        child: done
            ? const Icon(Icons.check_circle_rounded, color: AppTheme.accentGreen, size: 18)
            : const CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentOrange)),
      const SizedBox(width: 10),
      Text(label, style: TextStyle(
          color: done ? AppTheme.textSecondary : AppTheme.textPrimary, fontSize: 13)),
    ]),
  );

  Widget _idle() => Center(
    child: Padding(padding: const EdgeInsets.all(32), child: Column(
      mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 96, height: 96,
          decoration: BoxDecoration(color: AppTheme.cardBg, shape: BoxShape.circle,
              border: Border.all(color: AppTheme.cardBorder, width: 1.5)),
          child: const Icon(Icons.qr_code_scanner_rounded,
              color: AppTheme.textSecondary, size: 44),
        ),
        const SizedBox(height: 24),
        const Text('No Scan Performed', style: TextStyle(
            color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text(
          'Tap "Start Scan" to read your OBD-II port\nand analyze Diagnostic Trouble Codes.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14, height: 1.5)),
      ],
    )),
  );

  Widget _allClear() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        width: 96, height: 96,
        decoration: BoxDecoration(
          color: AppTheme.accentGreen.withAlpha(26), shape: BoxShape.circle,
          border: Border.all(color: AppTheme.accentGreen.withAlpha(77), width: 1.5),
        ),
        child: const Icon(Icons.check_circle_outline_rounded,
            color: AppTheme.accentGreen, size: 48),
      ),
      const SizedBox(height: 24),
      const Text('All Clear!', style: TextStyle(
          color: AppTheme.accentGreen, fontSize: 24, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      const Text('No active Diagnostic Trouble Codes detected.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14, height: 1.5)),
    ]),
  );

  Widget _results(AppState state) {
    final crit = state.activeDTCs.where((d) => d.severity == FaultSeverity.critical).length;
    final mod  = state.activeDTCs.where((d) => d.severity == FaultSeverity.moderate).length;
    final min  = state.activeDTCs.where((d) => d.severity == FaultSeverity.minor).length;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppTheme.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.cardBorder)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.assessment_rounded, color: AppTheme.accentOrange, size: 18),
              const SizedBox(width: 8),
              const Text('Scan Summary', style: TextStyle(
                  color: AppTheme.textPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('RF avg ~85%', style: TextStyle(
                  color: AppTheme.accentOrange.withAlpha(204), fontSize: 11, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              _chip(crit.toString(), 'Critical', AppTheme.criticalColor),
              const SizedBox(width: 8),
              _chip(mod.toString(),  'Moderate', AppTheme.moderateColor),
              const SizedBox(width: 8),
              _chip(min.toString(),  'Minor',    AppTheme.minorColor),
            ]),
          ]),
        ),
        const SizedBox(height: 16),
        SectionHeader(title: 'Active Fault Codes',
            subtitle: '${state.activeDTCs.length} DTC(s)',
            icon: Icons.bug_report_rounded),
        const SizedBox(height: 12),
        ...state.activeDTCs.map((dtc) => _DTCCard(
          dtc: dtc,
          isExpanded: _expanded == dtc.code,
          onTap: () => setState(() =>
              _expanded = _expanded == dtc.code ? null : dtc.code),
          onClear: () {
            if (_expanded == dtc.code) setState(() => _expanded = null);
            context.read<AppState>().clearDTC(dtc.code);
          },
        )),
      ]),
    );
  }

  Widget _chip(String val, String label, Color c) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: c.withAlpha(20), borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.withAlpha(51)),
      ),
      child: Column(children: [
        Text(val, style: TextStyle(color: c, fontSize: 22, fontWeight: FontWeight.w800)),
        Text(label, style: TextStyle(color: c.withAlpha(204), fontSize: 11, fontWeight: FontWeight.w600)),
      ]),
    ),
  );
}

// ── DTC Card ──────────────────────────────────────────────────────────────────

class _DTCCard extends StatelessWidget {
  final DiagnosticTroubleCode dtc;
  final bool isExpanded;
  final VoidCallback onTap, onClear;
  const _DTCCard({required this.dtc, required this.isExpanded,
      required this.onTap, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final color = dtc.severity.color;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg, borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isExpanded ? color.withAlpha(128) : AppTheme.cardBorder,
            width: isExpanded ? 1.5 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        InkWell(onTap: onTap,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: color.withAlpha(31), borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withAlpha(77)),
              ),
              child: Text(dtc.code, style: TextStyle(
                  color: color, fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 1)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(dtc.description, style: const TextStyle(
                  color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600)),
              Text(dtc.systemCategory,
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            ])),
            Column(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: color.withAlpha(31), borderRadius: BorderRadius.circular(6)),
                child: Text(dtc.severity.label,
                    style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 4),
              Icon(isExpanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
                  color: AppTheme.textSecondary, size: 20),
            ]),
          ])),
        ),
        // Confidence bar
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Row(children: [
            const Text('RF Confidence  ',
                style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: dtc.confidence,
                  backgroundColor: AppTheme.cardBorder, color: color, minHeight: 5))),
            const SizedBox(width: 8),
            Text('${(dtc.confidence * 100).round()}%',
                style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
        ),
        // Expanded details
        if (isExpanded) ...[
          const Divider(height: 1, color: AppTheme.cardBorder),
          _rootCauseSection(color),
          const Divider(height: 1, color: AppTheme.cardBorder),
          _repairSection(),
        ],
        // Clear button
        const Divider(height: 1, color: AppTheme.cardBorder),
        InkWell(onTap: onClear,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
              Icon(Icons.clear_rounded, color: AppTheme.accentRed, size: 15),
              SizedBox(width: 6),
              Text('Clear DTC', style: TextStyle(
                  color: AppTheme.accentRed, fontSize: 13, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _rootCauseSection(Color color) => Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [
        Icon(Icons.psychology_rounded, color: AppTheme.accentBlue, size: 15),
        SizedBox(width: 6),
        Text('AI Root Cause Analysis', style: TextStyle(
            color: AppTheme.accentBlue, fontSize: 13, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.accentBlue.withAlpha(13),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.accentBlue.withAlpha(38)),
        ),
        child: Text(dtc.rootCause,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.5)),
      ),
      if (dtc.requiresProfessional) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: AppTheme.accentYellow.withAlpha(20),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.accentYellow.withAlpha(77)),
          ),
          child: const Row(children: [
            Icon(Icons.build_rounded, color: AppTheme.accentYellow, size: 14),
            SizedBox(width: 8),
            Expanded(child: Text('Some steps require professional tools or expertise.',
                style: TextStyle(color: AppTheme.accentYellow, fontSize: 12))),
          ]),
        ),
      ],
    ]),
  );

  Widget _repairSection() => Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [
        Icon(Icons.menu_book_rounded, color: AppTheme.accentGreen, size: 15),
        SizedBox(width: 6),
        Text('NLP Repair Guidance', style: TextStyle(
            color: AppTheme.accentGreen, fontSize: 13, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 10),
      if (dtc.repairSteps.isEmpty)
        const Text('Connect to device and run a scan for detailed repair steps.',
            style: TextStyle(color: AppTheme.textMuted, fontSize: 12))
      else
        ...dtc.repairSteps.map((s) => _RepairTile(step: s)),
    ]),
  );
}

class _RepairTile extends StatelessWidget {
  final RepairStep step;
  const _RepairTile({required this.step});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 26, height: 26,
        margin: const EdgeInsets.only(top: 1),
        decoration: BoxDecoration(
          color: step.requiresProfessional
              ? AppTheme.accentYellow.withAlpha(31)
              : AppTheme.accentGreen.withAlpha(31),
          shape: BoxShape.circle,
          border: Border.all(color: step.requiresProfessional
              ? AppTheme.accentYellow.withAlpha(77)
              : AppTheme.accentGreen.withAlpha(77)),
        ),
        alignment: Alignment.center,
        child: Text('${step.stepNumber}', style: TextStyle(
            color: step.requiresProfessional ? AppTheme.accentYellow : AppTheme.accentGreen,
            fontSize: 11, fontWeight: FontWeight.w800)),
      ),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(step.instruction, style: const TextStyle(
            color: AppTheme.textPrimary, fontSize: 13, height: 1.45)),
        const SizedBox(height: 4),
        Row(children: [
          if (step.toolRequired != null) ...[
            const Icon(Icons.build_circle_outlined, color: AppTheme.textMuted, size: 12),
            const SizedBox(width: 4),
            Text(step.toolRequired!,
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            const SizedBox(width: 10),
          ],
          const Icon(Icons.schedule_outlined, color: AppTheme.textMuted, size: 12),
          const SizedBox(width: 4),
          Text(step.estimatedTime,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
        ]),
      ])),
    ]),
  );
}
