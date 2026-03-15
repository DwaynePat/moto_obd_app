import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(builder: (ctx, state, _) {
      return Scaffold(
        backgroundColor: AppTheme.primaryBg,
        appBar: AppBar(
          backgroundColor: AppTheme.primaryBg,
          title: const Text('Settings', style: TextStyle(color: AppTheme.textPrimary)),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            _connectionSection(ctx, state),
            const SizedBox(height: 20),
            _appSection(state),
            const SizedBox(height: 20),
            _deviceSection(state),
            const SizedBox(height: 20),
            _aboutSection(),
          ],
        ),
      );
    });
  }

  Widget _connectionSection(BuildContext ctx, AppState state) {
    final connected = state.connection.status == ConnectionStatus.connected;
    final connecting = state.connection.status == ConnectionStatus.connecting
        || state.connection.status == ConnectionStatus.scanning;
    final statusColor = connected ? AppTheme.accentGreen
        : connecting ? AppTheme.accentYellow : AppTheme.criticalColor;
    final statusLabel = connected ? 'Connected'
        : connecting ? 'Connecting...' : 'Disconnected';

    return _Section(title: 'OBD-II Connection', icon: Icons.bluetooth_rounded,
        color: AppTheme.accentBlue, children: [
      InkWell(
        onTap: () async {
          if (connected) { state.disconnect(); }
          else if (!connecting) { await state.connect(ctx); }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            Icon(Icons.bluetooth_rounded, color: statusColor, size: 18),
            const SizedBox(width: 12),
            const Text('Bluetooth Status',
                style: TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
            const Spacer(),
            Text(statusLabel, style: TextStyle(
                color: statusColor, fontWeight: FontWeight.w800, fontSize: 13)),
          ]),
        ),
      ),
      if (connected) ...[
        _Tile(icon: Icons.wifi_tethering_rounded, label: 'Device',
            value: state.connection.deviceName ?? '—', color: AppTheme.accentBlue),
        _Tile(icon: Icons.signal_cellular_alt_rounded, label: 'Signal',
            value: state.connection.signalStrength != null
                ? '${state.connection.signalStrength}%' : '—',
            color: AppTheme.accentGreen),
      ],
    ]);
  }

  Widget _appSection(AppState state) => _Section(
    title: 'Application', icon: Icons.tune_rounded, color: AppTheme.accentOrange,
    children: [
      _Tile(icon: Icons.memory_rounded, label: 'GRU Model',
          value: state.mlModelLoaded ? 'Loaded ✓' : 'Not loaded',
          color: state.mlModelLoaded ? AppTheme.accentGreen : AppTheme.accentRed),
      _Tile(icon: Icons.history_rounded, label: 'Scan History',
          value: '${state.scanHistory.length} sessions', color: AppTheme.accentBlue),
      _Tile(icon: Icons.bug_report_rounded, label: 'Active DTCs',
          value: '${state.activeDTCs.length}', color: AppTheme.accentOrange),
    ],
  );

  Widget _deviceSection(AppState state) => _Section(
    title: 'Device Info', icon: Icons.info_outline_rounded, color: AppTheme.accentBlue,
    children: [
      _Tile(icon: Icons.developer_board_rounded, label: 'Protocol',
          value: state.connection.protocol ?? '—', color: AppTheme.accentBlue),
      _Tile(icon: Icons.bolt_rounded, label: 'Battery Voltage',
          value: state.connection.voltage != null
              ? '${state.connection.voltage!.toStringAsFixed(1)} V' : '—',
          color: AppTheme.accentYellow),
    ],
  );

  Widget _aboutSection() => _Section(
    title: 'About', icon: Icons.shield_rounded, color: AppTheme.accentGreen,
    children: const [
      _Tile(icon: Icons.school_rounded, label: 'Project',
          value: 'MotoScanAI — Thesis', color: AppTheme.accentGreen),
      _Tile(icon: Icons.code_rounded, label: 'Version',
          value: '1.0.0', color: AppTheme.accentBlue),
      _Tile(icon: Icons.account_balance_rounded, label: 'Institution',
          value: 'Tarlac State University', color: AppTheme.accentOrange),
    ],
  );
}

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;
  const _Section({required this.title, required this.icon,
      required this.color, required this.children});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppTheme.cardBg, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.cardBorder),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(
            color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 10),
      ...children,
    ]),
  );
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  const _Tile({required this.icon, required this.label,
      required this.value, required this.color});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(children: [
      Icon(icon, color: color, size: 18),
      const SizedBox(width: 12),
      Expanded(child: Text(label,
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14))),
      Text(value, style: const TextStyle(
          color: AppTheme.textSecondary, fontSize: 13, fontWeight: FontWeight.w700)),
    ]),
  );
}
