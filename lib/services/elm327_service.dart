import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';

/// ELM327 Bluetooth Service — fixed, zero warnings.
class ELM327Service {
  BluetoothConnection? _connection;
  StreamSubscription<Uint8List>? _dataSub;
  final StringBuffer _buf = StringBuffer();
  final List<String> _lineQueue = [];
  final List<Completer<String>> _waiters = [];
  Timer? _keepAliveTimer;
  BluetoothDevice? _lastDevice;
  bool _reconnecting = false;
  bool _intentional  = false;

  bool get isConnected => _connection?.isConnected == true;

  // ── CONNECT ──────────────────────────────────────────────────────────────

  Future<bool> connect(BluetoothDevice device) async {
    try {
      _lastDevice  = device;
      _intentional = false;
      await disconnect();
      _lineQueue.clear();
      _waiters.clear();
      _buf.clear();

      _connection = await BluetoothConnection.toAddress(device.address)
          .timeout(const Duration(seconds: 15));

      await Future.delayed(const Duration(milliseconds: 1000));

      _dataSub = _connection!.input!.listen(
        _onData,
        onError: (Object e) { debugPrint('[ELM] RX error: $e'); _handleDisconnect(); },
        onDone:  ()          { debugPrint('[ELM] RX closed');   _handleDisconnect(); },
        cancelOnError: false,
      );

      final ok = await _init();
      if (!ok) { await disconnect(); return false; }

      _startKeepAlive();
      debugPrint('[ELM] Connected');
      return true;
    } catch (e) {
      debugPrint('[ELM] Connect error: $e');
      await disconnect();
      return false;
    }
  }

  // ── INIT ─────────────────────────────────────────────────────────────────

  Future<bool> _init() async {
    _sendRaw('\r');
    await Future.delayed(const Duration(milliseconds: 800));
    _lineQueue.clear(); _buf.clear();

    _sendRaw('ATZ');
    await Future.delayed(const Duration(milliseconds: 1500));
    _lineQueue.clear();

    _sendRaw('ATZ');
    await Future.delayed(const Duration(milliseconds: 2500));
    final atz = _lineQueue.join(' ');
    _lineQueue.clear(); _buf.clear();

    final ate0 = await _cmdAll('ATE0', ms: 3000);
    await Future.delayed(const Duration(milliseconds: 400));
    await _cmdFirst('ATE0', ms: 2000);
    await Future.delayed(const Duration(milliseconds: 300));
    await _cmdFirst('ATL0', ms: 2000);
    await Future.delayed(const Duration(milliseconds: 300));
    await _cmdFirst('ATS0', ms: 2000);
    await Future.delayed(const Duration(milliseconds: 300));
    await _cmdFirst('ATH0', ms: 2000);
    await Future.delayed(const Duration(milliseconds: 300));

    final sp   = await _cmdFirst('ATSP0', ms: 6000);
    await Future.delayed(const Duration(milliseconds: 500));
    final volt = await _cmdFirst('ATRV', ms: 3000);
    debugPrint('[ELM] ATZ=$atz sp=$sp volt=$volt');

    return ate0.isNotEmpty || atz.isNotEmpty ||
           (volt?.isNotEmpty == true) || (sp?.isNotEmpty == true);
  }

  // ── KEEP-ALIVE ───────────────────────────────────────────────────────────

  void _startKeepAlive() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
      if (!isConnected) { _keepAliveTimer?.cancel(); return; }
      try {
        _sendRaw('ATI');
        await Future.delayed(const Duration(milliseconds: 300));
        _lineQueue.clear();
      } catch (_) {}
    });
  }

  // ── AUTO-RECONNECT ───────────────────────────────────────────────────────

  void _handleDisconnect() {
    if (_intentional || _reconnecting || _lastDevice == null) return;
    _reconnecting = true;
    Future.delayed(const Duration(seconds: 2), () async {
      try { await connect(_lastDevice!); } finally { _reconnecting = false; }
    });
  }

  // ── DATA ─────────────────────────────────────────────────────────────────

  void _onData(Uint8List data) {
    final chunk = utf8.decode(data, allowMalformed: true);
    for (final ch in chunk.split('')) {
      if (ch == '>') { _flush(); _deliver('\x00PROMPT\x00'); }
      else if (ch == '\r' || ch == '\n') { _flush(); }
      else { _buf.write(ch); }
    }
  }

  void _flush() {
    final line = _buf.toString().trim();
    _buf.clear();
    if (line.isNotEmpty) _deliver(line);
  }

  void _deliver(String line) {
    if (_waiters.isNotEmpty) {
      final c = _waiters.removeAt(0);
      if (!c.isCompleted) c.complete(line);
    } else {
      _lineQueue.add(line);
    }
  }

  // ── SEND (CR only) ───────────────────────────────────────────────────────

  void _sendRaw(String cmd) {
    if (!isConnected) return;
    try {
      _connection!.output.add(Uint8List.fromList('$cmd\r'.codeUnits));
    } catch (e) { debugPrint('[ELM] Send error: $e'); }
  }

  // ── RECEIVE ──────────────────────────────────────────────────────────────

  Future<String?> _nextLine(Duration timeout) async {
    if (_lineQueue.isNotEmpty) return _lineQueue.removeAt(0);
    final c = Completer<String>();
    _waiters.add(c);
    try {
      return await c.future.timeout(timeout);
    } on TimeoutException {
      _waiters.remove(c);
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<String>> _cmdAll(String cmd, {int ms = 4000}) async {
    if (!isConnected) return [];
    _lineQueue.clear(); _buf.clear();
    _sendRaw(cmd);
    try { await _connection!.output.allSent; } catch (_) {}

    final results  = <String>[];
    final deadline = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(deadline)) {
      final rem = deadline.difference(DateTime.now());
      if (rem.isNegative) break;
      final line = await _nextLine(rem);
      if (line == null) break;
      if (line == '\x00PROMPT\x00') break;
      if (line.toUpperCase().trim() == cmd.toUpperCase().trim()) continue;
      if (line.trim().isEmpty) continue;
      results.add(line.trim());
    }
    return results;
  }

  Future<String?> _cmdFirst(String cmd, {int ms = 4000}) async {
    final lines = await _cmdAll(cmd, ms: ms);
    return lines.isNotEmpty ? lines.first : null;
  }

  // ── PUBLIC API ───────────────────────────────────────────────────────────

  Future<String?> sendCommand(String cmd,
      {Duration timeout = const Duration(seconds: 5)}) =>
      _cmdFirst(cmd, ms: timeout.inMilliseconds);

  Future<String?> _pid(String mode, String pid) async {
    final r = await _cmdFirst('$mode$pid', ms: 4000);
    if (r == null) return null;
    final up = r.toUpperCase();
    if (up.contains('NO DATA') || up.contains('ERROR') ||
        up.contains('UNABLE') || up.contains('STOPPED') || up.contains('?')) {
      return null;
    }
    return r;
  }

  Future<double?> getRPM() async {
    final r = await _pid('01', '0C');
    if (r == null) return null;
    try {
      final h = r.replaceAll(' ', '');
      if (h.length < 8) return null;
      final a = int.parse(h.substring(4, 6), radix: 16);
      final b = int.parse(h.substring(6, 8), radix: 16);
      return ((a * 256) + b) / 4.0;
    } catch (_) { return null; }
  }

  Future<double?> getSpeed() async {
    final r = await _pid('01', '0D');
    if (r == null) return null;
    try {
      final h = r.replaceAll(' ', '');
      if (h.length < 6) return null;
      return int.parse(h.substring(4, 6), radix: 16).toDouble();
    } catch (_) { return null; }
  }

  Future<double?> getCoolantTemp() async {
    final r = await _pid('01', '05');
    if (r == null) return null;
    try {
      final h = r.replaceAll(' ', '');
      if (h.length < 6) return null;
      return (int.parse(h.substring(4, 6), radix: 16) - 40).toDouble();
    } catch (_) { return null; }
  }

  Future<double?> getThrottle() async {
    final r = await _pid('01', '11');
    if (r == null) return null;
    try {
      final h = r.replaceAll(' ', '');
      if (h.length < 6) return null;
      return int.parse(h.substring(4, 6), radix: 16) * 100.0 / 255.0;
    } catch (_) { return null; }
  }

  Future<double?> getEngineLoad() async {
    final r = await _pid('01', '04');
    if (r == null) return null;
    try {
      final h = r.replaceAll(' ', '');
      if (h.length < 6) return null;
      return int.parse(h.substring(4, 6), radix: 16) * 100.0 / 255.0;
    } catch (_) { return null; }
  }

  Future<double?> getFuelTrim() async {
    final r = await _pid('01', '06');
    if (r == null) return null;
    try {
      final h = r.replaceAll(' ', '');
      if (h.length < 6) return null;
      return (int.parse(h.substring(4, 6), radix: 16) - 128) * 100.0 / 128.0;
    } catch (_) { return null; }
  }

  Future<double?> getBatteryVoltage() async {
    final r = await _cmdFirst('ATRV', ms: 3000);
    if (r == null) return null;
    try {
      final m = RegExp(r'(\d+\.?\d*)').firstMatch(r);
      return m != null ? double.tryParse(m.group(1)!) : null;
    } catch (_) { return null; }
  }

  Future<List<String>> readDTCs() async {
    final lines = await _cmdAll('03', ms: 8000);
    if (lines.isEmpty) return [];
    try {
      final dtcs = <String>[];
      for (final line in lines) {
        final up = line.toUpperCase().trim();
        if (up.contains('NO DATA') || up.contains('NO DTC') ||
            up.contains('ERROR')   || up.contains('UNABLE') ||
            up.contains('STOPPED') || up == '43' || up.contains('?')) continue;

        final h     = up.replaceAll(' ', '');
        final start = h.startsWith('43') ? 4 : 0;
        for (int i = start; i + 3 < h.length; i += 4) {
          final b1 = int.parse(h.substring(i,     i + 2), radix: 16);
          final b2 = int.parse(h.substring(i + 2, i + 4), radix: 16);
          if (b1 == 0 && b2 == 0) break;
          const px  = ['P', 'C', 'B', 'U'];
          final dtc = '${px[(b1 >> 6) & 0x03]}'
                      '${(b1 >> 4) & 0x03}'
                      '${(b1 & 0x0F).toRadixString(16).toUpperCase()}'
                      '${(b2 >> 4) & 0x0F}'
                      '${b2 & 0x0F}';
          if (!dtcs.contains(dtc)) dtcs.add(dtc);
        }
      }
      return dtcs;
    } catch (e) {
      debugPrint('[ELM] DTC parse error: $e');
      return [];
    }
  }

  // ── DISCONNECT ───────────────────────────────────────────────────────────

  Future<void> disconnect() async {
    _intentional = true;
    _keepAliveTimer?.cancel();
    _keepAliveTimer = null;
    await _dataSub?.cancel();
    _dataSub = null;
    for (final c in _waiters) {
      if (!c.isCompleted) c.completeError(StateError('disconnected'));
    }
    _waiters.clear();
    _lineQueue.clear();
    _buf.clear();
    try { await _connection?.close(); } catch (_) {}
    _connection = null;
  }

  void dispose() { disconnect(); }
}
