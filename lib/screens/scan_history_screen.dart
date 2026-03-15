import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class ScanHistoryScreen extends StatefulWidget {
  const ScanHistoryScreen({super.key});
  @override State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  int?    _expSession;
  String? _expCode;

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(builder: (ctx, state, _) {
      return Scaffold(
        backgroundColor: AppTheme.primaryBg,
        appBar: AppBar(
          backgroundColor: AppTheme.primaryBg,
          title: const Text('Scan History', style: TextStyle(color: AppTheme.textPrimary)),
          actions: [
            Padding(padding: const EdgeInsets.only(right: 14),
              child: Center(child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.accentBlue.withAlpha(26),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.accentBlue.withAlpha(77)),
                ),
                child: Text(
                  '${state.scanHistory.length} record${state.scanHistory.length == 1 ? '' : 's'}',
                  style: const TextStyle(color: AppTheme.accentBlue,
                      fontSize: 12, fontWeight: FontWeight.w700)),
              ))),
          ],
        ),
        body: state.scanHistory.isEmpty
            ? _empty()
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                itemCount: state.scanHistory.length,
                itemBuilder: (ctx, i) {
                  final s = state.scanHistory[i];
                  return _SessionCard(
                    session: s, idx: i,
                    isExpanded: _expSession == i,
                    expandedCode: _expSession == i ? _expCode : null,
                    onToggle: () => setState(() {
                      _expSession = _expSession == i ? null : i;
                      _expCode    = null;
                    }),
                    onToggleCode: (code) => setState(() =>
                        _expCode = _expCode == code ? null : code),
                  );
                }),
      );
    });
  }

  Widget _empty() => const Center(child: Column(
    mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.history_rounded, color: AppTheme.textSecondary, size: 64),
      SizedBox(height: 20),
      Text('No Scan History', style: TextStyle(
          color: AppTheme.textPrimary, fontSize: 20, fontWeight: FontWeight.w700)),
      SizedBox(height: 8),
      Text('Completed scans will appear here.',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
    ],
  ));
}

class _SessionCard extends StatelessWidget {
  final ScanSession session;
  final int idx;
  final bool isExpanded;
  final String? expandedCode;
  final VoidCallback onToggle;
  final void Function(String) onToggleCode;
  const _SessionCard({required this.session, required this.idx,
      required this.isExpanded, required this.expandedCode,
      required this.onToggle, required this.onToggleCode});

  String _fmt(DateTime dt) {
    const m = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = dt.hour > 12 ? dt.hour - 12 : dt.hour == 0 ? 12 : dt.hour;
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '${m[dt.month-1]} ${dt.day}, ${dt.year}  ·  $h:$min $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final crit    = session.dtcs.where((d) => d.severity == FaultSeverity.critical).length;
    final allClear= session.dtcs.isEmpty;
    final color   = allClear ? AppTheme.accentGreen
        : crit > 0 ? AppTheme.criticalColor : AppTheme.moderateColor;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg, borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isExpanded ? AppTheme.accentBlue.withAlpha(102) : AppTheme.cardBorder,
            width: isExpanded ? 1.5 : 1),
      ),
      child: Column(children: [
        InkWell(onTap: onToggle,
          borderRadius: BorderRadius.vertical(
              top: const Radius.circular(16),
              bottom: Radius.circular(isExpanded ? 0 : 16)),
          child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: color.withAlpha(26),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color.withAlpha(77)),
              ),
              child: Icon(
                allClear ? Icons.check_circle_outline_rounded : Icons.bug_report_rounded,
                color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Scan #${idx + 1}', style: const TextStyle(
                  color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(_fmt(session.scannedAt),
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(allClear ? 'All Clear' : '${session.dtcs.length} DTC${session.dtcs.length==1?'':'s'}',
                  style: TextStyle(color: allClear ? AppTheme.accentGreen : AppTheme.textPrimary,
                      fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Icon(isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                  color: AppTheme.textSecondary, size: 18),
            ]),
          ])),
        ),

        if (!isExpanded && session.dtcs.isNotEmpty) ...[
          const Divider(height: 1, color: AppTheme.cardBorder),
          Padding(padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Wrap(spacing: 6, runSpacing: 6,
              children: session.dtcs.map((d) {
                final c = d.severity.color;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: c.withAlpha(26), borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: c.withAlpha(77)),
                  ),
                  child: Text(d.code, style: TextStyle(
                      color: c, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                );
              }).toList(),
            )),
        ],

        if (isExpanded && session.dtcs.isNotEmpty) ...[
          const Divider(height: 1, color: AppTheme.cardBorder),
          Padding(padding: const EdgeInsets.all(14),
            child: Column(children: session.dtcs.map((d) =>
                _HistoryDTCTile(dtc: d, isExpanded: expandedCode == d.code,
                    onTap: () => onToggleCode(d.code))
            ).toList())),
        ],

        if (isExpanded && session.dtcs.isEmpty) ...[
          const Divider(height: 1, color: AppTheme.cardBorder),
          const Padding(padding: EdgeInsets.all(16),
            child: Text('No fault codes detected in this scan.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13))),
        ],

        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: const BoxDecoration(
            color: Color(0xFF0F1520),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
          ),
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.lock_outline_rounded, color: AppTheme.textMuted, size: 12),
            SizedBox(width: 5),
            Text('Read-only record', style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          ]),
        ),
      ]),
    );
  }
}

class _HistoryDTCTile extends StatelessWidget {
  final DiagnosticTroubleCode dtc;
  final bool isExpanded;
  final VoidCallback onTap;
  const _HistoryDTCTile({required this.dtc, required this.isExpanded, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final c = dtc.severity.color;
    return GestureDetector(onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.primaryBg, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isExpanded ? c.withAlpha(102) : AppTheme.cardBorder),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: c.withAlpha(31), borderRadius: BorderRadius.circular(6),
                border: Border.all(color: c.withAlpha(77)),
              ),
              child: Text(dtc.code, style: TextStyle(
                  color: c, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(dtc.description,
                style: const TextStyle(color: AppTheme.textPrimary,
                    fontSize: 13, fontWeight: FontWeight.w600))),
            Icon(isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                color: AppTheme.textSecondary, size: 18),
          ]),
          if (isExpanded) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppTheme.cardBorder),
            const SizedBox(height: 10),
            const Row(children: [
              Icon(Icons.psychology_rounded, color: AppTheme.accentBlue, size: 13),
              SizedBox(width: 6),
              Text('Root Cause', style: TextStyle(
                  color: AppTheme.accentBlue, fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 6),
            Text(dtc.rootCause, style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 12, height: 1.5)),
          ],
        ]),
      ),
    );
  }
}
