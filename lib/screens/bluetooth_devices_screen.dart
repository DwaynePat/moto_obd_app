import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import '../theme/app_theme.dart';
import '../services/elm327_service.dart';

class BluetoothDevicesScreen extends StatefulWidget {
  final ELM327Service? elm327;
  const BluetoothDevicesScreen({super.key, this.elm327});

  @override
  State<BluetoothDevicesScreen> createState() => _BluetoothDevicesScreenState();
}

class _BluetoothDevicesScreenState extends State<BluetoothDevicesScreen> {
  bool _loading    = true;
  bool _connecting = false;
  String? _error;
  List<BluetoothDevice> _devices = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final all = await FlutterBluetoothSerial.instance.getBondedDevices();
      all.sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));
      if (!mounted) return;
      setState(() { _devices = all; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _select(BluetoothDevice d) async {
    if (widget.elm327 == null) { Navigator.pop(context, d); return; }

    setState(() => _connecting = true);
    final ok = await widget.elm327!.connect(d);
    if (!mounted) return;

    if (ok) {
      Navigator.pop(context, d);
    } else {
      setState(() => _connecting = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Failed to connect. Please try again.'),
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryBg,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryBg,
        title: const Text('Select Bluetooth Device',
            style: TextStyle(color: AppTheme.textPrimary)),
        actions: [
          IconButton(
            onPressed: _loading || _connecting ? null : _load,
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.textPrimary),
          ),
        ],
      ),
      body: _connecting
          ? const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Connecting to ELM327...',
                    style: TextStyle(color: AppTheme.textSecondary)),
              ]),
            )
          : _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _ErrorView(error: _error!, onRetry: _load)
                  : _devices.isEmpty
                      ? _EmptyView(onRetry: _load)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: _devices.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (ctx, i) {
                            final d    = _devices[i];
                            final name = (d.name?.trim().isNotEmpty == true)
                                ? d.name!.trim()
                                : 'Unknown Device';
                            return InkWell(
                              onTap: () => _select(d),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppTheme.cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppTheme.cardBorder),
                                ),
                                child: Row(children: [
                                  const Icon(Icons.bluetooth_rounded,
                                      color: AppTheme.accentBlue),
                                  const SizedBox(width: 12),
                                  Expanded(child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(name, style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 14, fontWeight: FontWeight.w700)),
                                      Text(d.address, style: const TextStyle(
                                          color: AppTheme.textSecondary, fontSize: 12)),
                                    ],
                                  )),
                                  const Icon(Icons.chevron_right_rounded,
                                      color: AppTheme.textMuted),
                                ]),
                              ),
                            );
                          },
                        ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final VoidCallback onRetry;
  const _EmptyView({required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.bluetooth_disabled_rounded,
            color: AppTheme.textSecondary, size: 48),
        const SizedBox(height: 16),
        const Text('No paired devices found.',
            style: TextStyle(color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 8),
        const Text(
          'Pair your ELM327 adapter in Android Bluetooth settings first, '
          'then return here and refresh.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
        const SizedBox(height: 16),
        FilledButton(onPressed: onRetry, child: const Text('Refresh')),
      ],
    )),
  );
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(padding: const EdgeInsets.all(24), child: Column(
      mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.error_outline_rounded,
            color: AppTheme.criticalColor, size: 48),
        const SizedBox(height: 12),
        const Text('Failed to load devices',
            style: TextStyle(color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 8),
        Text(error, textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        const SizedBox(height: 16),
        FilledButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    )),
  );
}
