import 'package:flutter/material.dart';
import '../models/models.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';

class ConnectionBanner extends StatelessWidget {
  final AppState state;
  final VoidCallback? onConnect;
  const ConnectionBanner({super.key, required this.state, this.onConnect});

  @override
  Widget build(BuildContext context) {
    final status = state.connection.status;
    Color color;
    IconData icon;
    String title, subtitle;
    VoidCallback? onTap;

    switch (status) {
      case ConnectionStatus.connected:
        color    = AppTheme.accentGreen;
        icon     = Icons.bluetooth_connected_rounded;
        title    = state.connection.deviceName ?? 'OBD-II Scanner';
        subtitle = '${state.connection.signalStrength}% signal  ·  Ready for scan';
        onTap    = state.disconnect;
        break;
      case ConnectionStatus.connecting:
        color    = AppTheme.accentYellow;
        icon     = Icons.bluetooth_searching_rounded;
        title    = 'Initializing adapter...';
        subtitle = 'Please wait';
        onTap    = null;
        break;
      case ConnectionStatus.scanning:
        color    = AppTheme.accentYellow;
        icon     = Icons.bluetooth_searching_rounded;
        title    = 'Searching for devices...';
        subtitle = 'Please wait';
        onTap    = null;
        break;
      case ConnectionStatus.disconnected:
        color    = AppTheme.textMuted;
        icon     = Icons.bluetooth_disabled_rounded;
        title    = 'No OBD-II Device';
        subtitle = 'Tap to connect via Bluetooth';
        onTap    = onConnect;
        break;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withAlpha(18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withAlpha(64)),
        ),
        child: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(color: color.withAlpha(26), shape: BoxShape.circle),
            child: (status == ConnectionStatus.connecting ||
                    status == ConnectionStatus.scanning)
                ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: CircularProgressIndicator(strokeWidth: 2, color: color))
                : Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(
                color: color, fontSize: 13, fontWeight: FontWeight.w700)),
            Text(subtitle, style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 11)),
          ])),
          if (status == ConnectionStatus.disconnected)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.accentBlue.withAlpha(26),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.accentBlue.withAlpha(77)),
              ),
              child: const Text('Connect',
                  style: TextStyle(color: AppTheme.accentBlue,
                      fontSize: 12, fontWeight: FontWeight.w700)),
            ),
        ]),
      ),
    );
  }
}
