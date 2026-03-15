import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

/// Diagnostic ELM327 Connection Tester
/// This screen helps debug why your ELM327 v2.1 isn't connecting
class ELM327DiagnosticScreen extends StatefulWidget {
  const ELM327DiagnosticScreen({super.key});

  @override
  State<ELM327DiagnosticScreen> createState() => _ELM327DiagnosticScreenState();
}

class _ELM327DiagnosticScreenState extends State<ELM327DiagnosticScreen> {
  final List<String> _logs = [];
  BluetoothConnection? _connection;
  StreamSubscription<Uint8List>? _dataSubscription;
  String _buffer = '';
  
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _selectedDevice;
  bool _scanning = false;
  bool _connecting = false;

  void _log(String msg) {
    setState(() => _logs.add('[${DateTime.now().toString().substring(11, 19)}] $msg'));
    debugPrint(msg);
  }

  @override
  void initState() {
    super.initState();
    _scanDevices();
  }

  Future<void> _scanDevices() async {
    setState(() {
      _scanning = true;
      _logs.clear();
    });
    
    _log('🔍 Scanning for paired Bluetooth devices...');
    
    try {
      // Check if Bluetooth is enabled
      final isEnabled = await FlutterBluetoothSerial.instance.isEnabled;
      _log('Bluetooth enabled: $isEnabled');
      
      if (isEnabled == false) {
        _log('❌ ERROR: Bluetooth is disabled! Enable it in Android settings.');
        setState(() => _scanning = false);
        return;
      }

      // Get bonded/paired devices
      final devices = await FlutterBluetoothSerial.instance.getBondedDevices();
      _log('Found ${devices.length} paired devices:');
      
      for (final device in devices) {
        _log('  • ${device.name ?? "Unknown"} (${device.address})');
      }

      setState(() {
        _devices = devices;
        _scanning = false;
      });

      if (devices.isEmpty) {
        _log('⚠️  No paired devices found!');
        _log('   1. Go to Android Settings → Bluetooth');
        _log('   2. Pair your ELM327 (usually named "OBDII", "CHX", "V2.1-ELM327")');
        _log('   3. Come back and tap Scan Again');
      }
    } catch (e) {
      _log('❌ ERROR scanning devices: $e');
      setState(() => _scanning = false);
    }
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    setState(() {
      _connecting = true;
      _selectedDevice = device;
    });

    _log('');
    _log('🔗 Connecting to ${device.name} (${device.address})...');

    try {
      // Close existing connection
      await _disconnect(silent: true);

      // Attempt connection
      _log('Opening Bluetooth socket...');
      _connection = await BluetoothConnection.toAddress(device.address)
          .timeout(const Duration(seconds: 10));
      
      _log('✅ Socket opened successfully!');
      _log('Connection type: ${_connection!.isConnected ? "CONNECTED" : "DISCONNECTED"}');

      // Listen to incoming data
      _dataSubscription = _connection!.input!.listen(
        (data) {
          final text = utf8.decode(data, allowMalformed: true);
          _buffer += text;
          
          _log('📥 RX: ${_formatData(text)}');

          // Check for prompt
          if (_buffer.contains('>')) {
            _log('   Got ELM327 prompt ">"');
          }
        },
        onError: (e) => _log('❌ RX error: $e'),
        onDone: () => _log('⚠️  RX stream closed'),
        cancelOnError: false,
      );

      _log('');
      _log('🔧 Starting ELM327 initialization...');
      
      // Wait a bit for the chip to be ready
      await Future.delayed(const Duration(milliseconds: 500));

      // Test 1: Wake up
      _log('');
      _log('TEST 1: Waking up chip');
      await _sendCommand('\r');
      await Future.delayed(const Duration(milliseconds: 500));

      // Test 2: ATZ (reset)
      _log('');
      _log('TEST 2: Sending ATZ (reset)');
      await _sendCommand('ATZ');
      await Future.delayed(const Duration(milliseconds: 2000));

      // Test 3: ATI (version info)
      _log('');
      _log('TEST 3: Sending ATI (get version)');
      await _sendCommand('ATI');
      await Future.delayed(const Duration(milliseconds: 1000));

      // Test 4: ATE0 (echo off)
      _log('');
      _log('TEST 4: Sending ATE0 (disable echo)');
      await _sendCommand('ATE0');
      await Future.delayed(const Duration(milliseconds: 1000));

      // Test 5: ATRV (voltage)
      _log('');
      _log('TEST 5: Sending ATRV (read voltage)');
      await _sendCommand('ATRV');
      await Future.delayed(const Duration(milliseconds: 1000));

      _log('');
      _log('✅ All tests completed!');
      _log('If you see responses above, ELM327 is working.');
      _log('If NO responses, the adapter may be faulty or incompatible.');

      setState(() => _connecting = false);

    } on TimeoutException {
      _log('❌ TIMEOUT: Connection attempt took too long (>10 seconds)');
      _log('   Possible causes:');
      _log('   • ELM327 is not plugged into OBD-II port');
      _log('   • Vehicle ignition is OFF');
      _log('   • Wrong Bluetooth device selected');
      _log('   • Faulty ELM327 adapter');
      await _disconnect();
      setState(() => _connecting = false);
    } catch (e) {
      _log('❌ ERROR: $e');
      await _disconnect();
      setState(() => _connecting = false);
    }
  }

  Future<void> _sendCommand(String cmd) async {
    if (_connection == null) return;

    final text = cmd.trim();
    _log('📤 TX: "$text"');

    try {
      // FIX 3: ELM327 requires CR (\r) only — \r\n causes double-echo on clones
      final bytes = Uint8List.fromList('$text\r'.codeUnits);
      _connection!.output.add(bytes);
      await _connection!.output.allSent;
    } catch (e) {
      _log('❌ TX error: $e');
    }
  }

  Future<void> _disconnect({bool silent = false}) async {
    if (!silent) _log('Disconnecting...');
    
    await _dataSubscription?.cancel();
    _dataSubscription = null;
    
    await _connection?.close();
    _connection = null;
    
    _buffer = '';
    
    if (!silent) _log('Disconnected');
  }

  String _formatData(String data) {
    return data
        .replaceAll('\r', '↵')
        .replaceAll('\n', '⏎')
        .replaceAll(RegExp(r'[^\x20-\x7E↵⏎]'), '?');
  }

  @override
  void dispose() {
    _disconnect(silent: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ELM327 Diagnostic Tool'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => setState(() => _logs.clear()),
            tooltip: 'Clear logs',
          ),
        ],
      ),
      body: Column(
        children: [
          // Device selector
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[850],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Paired Devices:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    if (!_scanning && !_connecting)
                      TextButton.icon(
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Scan Again'),
                        onPressed: _scanDevices,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_scanning)
                  const Center(child: CircularProgressIndicator())
                else if (_devices.isEmpty)
                  const Text('No paired devices found', style: TextStyle(color: Colors.orange))
                else
                  DropdownButton<BluetoothDevice>(
                    isExpanded: true,
                    hint: const Text('Select ELM327 device'),
                    value: _selectedDevice,
                    items: _devices.map((d) {
                      return DropdownMenuItem(
                        value: d,
                        child: Text('${d.name ?? "Unknown"} (${d.address})'),
                      );
                    }).toList(),
                    onChanged: _connecting ? null : (device) {
                      if (device != null) _connectToDevice(device);
                    },
                  ),
              ],
            ),
          ),

          // Connection status
          if (_connecting)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.blue[900],
              child: const Row(
                children: [
                  SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  SizedBox(width: 12),
                  Text('Connecting and testing...'),
                ],
              ),
            ),

          if (_connection != null && !_connecting)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.green[900],
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Connected to ${_selectedDevice?.name}'),
                  ),
                  TextButton(
                    child: const Text('Disconnect'),
                    onPressed: () {
                      _disconnect();
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),

          // Log output
          Expanded(
            child: Container(
              color: Colors.black,
              child: _logs.isEmpty
                  ? const Center(
                      child: Text(
                        'Tap "Scan Again" to start',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: _logs.length,
                      itemBuilder: (context, i) {
                        final log = _logs[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            log,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              color: log.contains('ERROR') || log.contains('❌')
                                  ? Colors.red
                                  : log.contains('⚠️')
                                      ? Colors.orange
                                      : log.contains('✅')
                                          ? Colors.green
                                          : log.contains('📤') || log.contains('📥')
                                              ? Colors.cyan
                                              : Colors.white70,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
