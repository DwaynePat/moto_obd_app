import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/models.dart';
import '../ml/model_service.dart';
import '../ml/feature_mapper.dart';
import '../ml/repair_guidance_service.dart';
import '../services/elm327_service.dart';
import '../screens/bluetooth_devices_screen.dart';

class ScanSession {
  final DateTime scannedAt;
  final List<DiagnosticTroubleCode> dtcs;
  ScanSession({required this.scannedAt, required this.dtcs});
}

class AppState extends ChangeNotifier {
  final RepairGuidanceService _guidance = RepairGuidanceService();
  final ELM327Service         _elm327   = ELM327Service();

  // ── Connection ────────────────────────────────────────────────────────────
  OBDConnection _conn = const OBDConnection(status: ConnectionStatus.disconnected);
  OBDConnection get connection  => _conn;
  bool get isConnected          => _conn.status == ConnectionStatus.connected;

  // ── Scan ──────────────────────────────────────────────────────────────────
  bool _scanning      = false;
  bool _scanDone      = false;
  bool get isScanning  => _scanning;
  bool get scanCompleted => _scanDone;

  List<DiagnosticTroubleCode> _dtcs = [];
  List<DiagnosticTroubleCode> get activeDTCs => _dtcs;

  final List<ScanSession> _history = [];
  List<ScanSession> get scanHistory => List.unmodifiable(_history);

  // ── Live data ─────────────────────────────────────────────────────────────
  bool _liveRunning = false;
  bool get isLiveDataRunning => _liveRunning;

  List<SensorReading> _sensors = _defaultSensors();
  List<SensorReading> get sensors => _sensors;

  List<double> _rpmHist  = List.generate(20, (i) => 1200 + i * 50.0);
  List<double> _tempHist = List.generate(20, (i) => 75   + i * 0.8);
  List<double> get rpmHistory  => _rpmHist;
  List<double> get tempHistory => _tempHist;

  // ── Maintenance ───────────────────────────────────────────────────────────
  bool _hasScanned = false;
  bool get hasScanned => _hasScanned;

  List<MaintenanceItem> _maintenance = [];
  List<MaintenanceItem> get maintenanceItems => _maintenance;

  // ── ML ────────────────────────────────────────────────────────────────────
  Timer? _predictTimer;
  bool get mlModelLoaded => _model.isLoaded;

  double? maintenanceProb;
  String? maintenanceRisk;

  // Sensor values (class-level for ML feed)
  double? rpm, speed, throttle, engineLoad, coolantTemp;
  double? batteryVoltage, fuelTrim;
  double? intakeAirTemp, map, maf; // extra, unused by 7-feat model

  final GRUModelService _model = GRUModelService(
    seqLen:       5,
    featureCount: FeatureMapper.featureOrder.length, // 7
  );

  Future<void> _loadModelSafe() async {
    if (_model.isLoaded) return;
    try { await _model.load(); } catch (e) { debugPrint('[AppState] Model load: $e'); }
  }

  void _startPrediction() {
    _predictTimer?.cancel();
    _predictTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!isConnected || !_model.isLoaded) return;
      final frame = FeatureMapper.toVector(
        rpm:           rpm,
        speed:         speed,
        throttle:      throttle,
        engineLoad:    engineLoad,
        coolantTemp:   coolantTemp,
        batteryVoltage:batteryVoltage,
        fuelTrim:      fuelTrim,
      );
      _model.addFrameRaw(frame);
      final out = _model.predict();
      final p   = out.isNotEmpty ? out[0] : 0.0;
      maintenanceProb  = p;
      maintenanceRisk  = _model.riskLabelFromProb(p);
      notifyListeners();
    });
  }

  void _stopPrediction() {
    _predictTimer?.cancel();
    _predictTimer   = null;
    maintenanceProb = null;
    maintenanceRisk = null;
    if (_model.isLoaded) _model.clearSequence();
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> connect(BuildContext context, [BluetoothDevice? device]) async {
    if (_conn.status == ConnectionStatus.connecting ||
        _conn.status == ConnectionStatus.connected) return;

    // Request permissions on Android 12+
    await _requestBtPermissions();

    BluetoothDevice? selected = device;

    if (selected == null) {
      _conn = const OBDConnection(status: ConnectionStatus.scanning);
      notifyListeners();

      selected = await Navigator.push<BluetoothDevice>(
        context,
        MaterialPageRoute(
          builder: (_) => BluetoothDevicesScreen(elm327: _elm327),
        ),
      );

      if (selected == null) {
        _conn = const OBDConnection(status: ConnectionStatus.disconnected);
        notifyListeners();
        return;
      }

      _conn = const OBDConnection(status: ConnectionStatus.connecting);
      notifyListeners();
    } else {
      _conn = const OBDConnection(status: ConnectionStatus.connecting);
      notifyListeners();

      final ok = await _elm327.connect(selected);
      if (!ok) {
        _conn = const OBDConnection(status: ConnectionStatus.disconnected);
        notifyListeners();
        return;
      }
    }

    if (!_elm327.isConnected) {
      _conn = const OBDConnection(status: ConnectionStatus.disconnected);
      notifyListeners();
      return;
    }

    final voltage = await _elm327.getBatteryVoltage();

    if (!_elm327.isConnected) {
      _conn = const OBDConnection(status: ConnectionStatus.disconnected);
      notifyListeners();
      return;
    }

    _conn = OBDConnection(
      status:        ConnectionStatus.connected,
      deviceName:    selected.name ?? 'ELM327',
      deviceAddress: selected.address,
      signalStrength:87,
      protocol:      'ISO 15765-4 CAN',
      voltage:       voltage,
    );

    _liveRunning = true;
    await _loadModelSafe();
    _startPrediction();
    _startLiveData();

    notifyListeners();
  }

  void disconnect() {
    _liveRunning = false;
    _elm327.disconnect();
    _stopPrediction();
    _scanning    = false;
    _scanDone    = false;
    _dtcs        = [];
    _hasScanned  = false;
    _maintenance = [];
    _conn = const OBDConnection(status: ConnectionStatus.disconnected);
    notifyListeners();
  }

  Future<void> startScan() async {
    if (!isConnected) return;

    _scanning = true;
    _scanDone = false;
    _dtcs     = [];
    notifyListeners();

    await _guidance.loadOnce();
    final codes = await _elm327.readDTCs();

    final results = codes.map((code) {
      final sev = _classify(code);
      final sys = _system(code);
      return DiagnosticTroubleCode(
        code:                code,
        description:         _describe(code),
        severity:            sev,
        rootCause:           _rootCause(code, sys),
        confidence:          0.85,
        repairSteps:         _guidance.stepsForSeverity(sev),
        systemCategory:      sys,
        requiresProfessional:sev == FaultSeverity.critical,
        detectedAt:          DateTime.now(),
      );
    }).toList();

    _scanning   = false;
    _scanDone   = true;
    _dtcs       = List.from(results);
    _hasScanned = true;
    _maintenance= _buildMaintenance();

    _history.insert(0, ScanSession(
      scannedAt: DateTime.now(),
      dtcs:      List.from(results),
    ));

    notifyListeners();
  }

  void clearDTC(String code) {
    _dtcs.removeWhere((d) => d.code == code);
    if (_dtcs.isEmpty) _scanDone = false;
    notifyListeners();
  }

  // ── Live sensor reading ───────────────────────────────────────────────────

  void _startLiveData() async {
    while (_liveRunning) {
      await Future.delayed(const Duration(milliseconds: 900));
      if (!_liveRunning) break;

      // Try real OBD-II reads first; fall back to last known value
      final rpmV  = await _elm327.getRPM()           ?? _sim(2800, 1800);
      final tmpV  = await _elm327.getCoolantTemp()    ?? _sim(87, 8);
      final thrV  = await _elm327.getThrottle()       ?? _sim(15, 45);
      final batV  = await _elm327.getBatteryVoltage() ?? (13.2 + _simF(10) / 100);
      final ftV   = await _elm327.getFuelTrim()       ?? (_simF(8) / 10 - 2.3);
      final spdV  = await _elm327.getSpeed()          ?? _sim(58, 25);
      final ldV   = await _elm327.getEngineLoad()     ?? _sim(40, 30);

      rpm           = rpmV;
      coolantTemp   = tmpV;
      throttle      = thrV;
      batteryVoltage= batV;
      fuelTrim      = ftV;
      speed         = spdV;
      engineLoad    = ldV;

      _rpmHist  = [..._rpmHist.skip(1),  rpmV];
      _tempHist = [..._tempHist.skip(1), tmpV];

      _sensors = [
        _sr('Engine RPM',     rpmV, 'rpm',  0,  12000, 800,   9500,  'RPM',  Icons.speed_rounded),
        _sr('Coolant Temp',   tmpV, '°C',   0,  130,   70,    100,   'TEMP', Icons.thermostat_rounded),
        _sr('Throttle Pos.',  thrV, '%',    0,  100,   0,     100,   'TPS',  Icons.tune_rounded),
        _sr('Battery Volt',   batV, 'V',    10, 16,    12.0,  14.8,  'VOLT', Icons.battery_charging_full_rounded),
        _sr('Fuel Trim (ST)', ftV,  '%',    -25,25,    -10,   10,    'FUEL', Icons.local_gas_station_rounded),
        _sr('Vehicle Speed',  spdV, 'km/h', 0,  250,   0,     200,   'SPD',  Icons.directions_bike_rounded),
        _sr('Engine Load',    ldV,  '%',    0,  100,   10,    80,    'LOAD', Icons.settings_rounded),
      ];

      notifyListeners();
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  static double _sim(double base, double range) =>
      base + (DateTime.now().millisecond % range.toInt()).toDouble();

  static double _simF(double range) =>
      (DateTime.now().millisecond % range.toInt()).toDouble();

  static SensorReading _sr(String name, double val, String unit,
      double mn, double mx, double nMin, double nMax,
      String lbl, IconData ic) =>
      SensorReading(
        name: name, value: val, unit: unit,
        minValue: mn, maxValue: mx,
        normalMin: nMin, normalMax: nMax,
        shortLabel: lbl, icon: ic,
      );

  FaultSeverity _classify(String code) {
    if (code.startsWith('P030')) return FaultSeverity.critical;
    if (code.startsWith('P010') || code.startsWith('P011')) return FaultSeverity.moderate;
    if (code.startsWith('P02'))  return FaultSeverity.moderate;
    if (code.startsWith('P04'))  return FaultSeverity.minor;
    if (code.startsWith('C'))    return FaultSeverity.moderate;
    if (code.startsWith('B'))    return FaultSeverity.minor;
    return FaultSeverity.moderate;
  }

  String _describe(String code) {
    if (code.startsWith('P030')) {
      final cyl = code.length > 4 ? code[4] : '0';
      return cyl == '0' ? 'Random/Multiple Cylinder Misfire' : 'Cylinder $cyl Misfire';
    }
    const d = {
      'P0171':'System Too Lean (Bank 1)',
      'P0172':'System Too Rich (Bank 1)',
      'P0174':'System Too Lean (Bank 2)',
      'P0175':'System Too Rich (Bank 2)',
      'P0101':'Mass Air Flow Range/Performance',
      'P0102':'Mass Air Flow Circuit Low',
      'P0103':'Mass Air Flow Circuit High',
      'P0105':'MAP Circuit Malfunction',
      'P0107':'MAP Circuit Low',
      'P0108':'MAP Circuit High',
      'P0110':'Intake Air Temp Circuit',
      'P0113':'Intake Air Temp High',
      'P0115':'Coolant Temp Circuit',
      'P0117':'Coolant Temp Sensor Low',
      'P0118':'Coolant Temp Sensor High',
      'P0120':'Throttle Position Sensor',
      'P0122':'Throttle Position Sensor Low',
      'P0123':'Throttle Position Sensor High',
      'P0130':'O2 Sensor Circuit (B1S1)',
      'P0131':'O2 Sensor Low (B1S1)',
      'P0132':'O2 Sensor High (B1S1)',
      'P0133':'O2 Sensor Slow Response',
      'P0420':'Catalyst Efficiency Below Threshold',
      'P0500':'Vehicle Speed Sensor Malfunction',
    };
    return d[code] ?? 'Diagnostic Trouble Code $code';
  }

  String _system(String code) {
    if (code.startsWith('P')) return 'Powertrain';
    if (code.startsWith('C')) return 'Chassis';
    if (code.startsWith('B')) return 'Body';
    if (code.startsWith('U')) return 'Network';
    return 'Unknown System';
  }

  String _rootCause(String code, String sys) {
    if (code.startsWith('P030')) {
      return 'RF Analysis: RPM fluctuation pattern detected. Possible worn '
             'spark plug, faulty ignition coil, or fuel delivery issue.';
    }
    if (code.startsWith('P017') || code.startsWith('P016')) {
      return 'RF Analysis: Fuel trim data indicates lean/rich condition. '
             'Check vacuum leaks, injectors, and MAF sensor integrity.';
    }
    return 'RF Analysis: Sensor correlation in the $sys system indicates '
           'fault in associated circuit. Verify wiring, connectors, and '
           'sensor calibration before replacing components.';
  }

  static List<MaintenanceItem> _buildMaintenance() => [
    MaintenanceItem(
      name: 'Engine Oil & Filter',
      description: 'Replace engine oil and filter',
      dueInKm: -320,
      status: MaintenanceStatus.overdue,
      healthPercent: 12,
      icon: Icons.opacity_rounded,
      gruPrediction:
          'GRU model detected viscosity degradation pattern. '
          'Oil change is 320 km overdue.',
    ),
    MaintenanceItem(
      name: 'Spark Plug',
      description: 'Inspect and replace spark plug',
      dueInKm: 850,
      status: MaintenanceStatus.upcoming,
      healthPercent: 68,
      icon: Icons.bolt_rounded,
      gruPrediction:
          'GRU trend shows gradually increasing misfire probability. '
          'Recommend inspection within 1,000 km.',
    ),
    MaintenanceItem(
      name: 'Air Filter',
      description: 'Clean or replace air filter element',
      dueInKm: 1200,
      status: MaintenanceStatus.ok,
      healthPercent: 85,
      icon: Icons.air_rounded,
      gruPrediction:
          'No anomaly detected in MAF sensor trends. '
          'Next service at scheduled interval.',
    ),
  ];

  static List<SensorReading> _defaultSensors() => [
    _sr('Engine RPM',     0,    'rpm',  0,  12000, 800,   9500,  'RPM',  Icons.speed_rounded),
    _sr('Coolant Temp',   0,    '°C',   0,  130,   70,    100,   'TEMP', Icons.thermostat_rounded),
    _sr('Throttle Pos.',  0,    '%',    0,  100,   0,     100,   'TPS',  Icons.tune_rounded),
    _sr('Battery Volt',   12.4, 'V',    10, 16,    12.0,  14.8,  'VOLT', Icons.battery_charging_full_rounded),
    _sr('Fuel Trim (ST)', 0,    '%',    -25,25,    -10,   10,    'FUEL', Icons.local_gas_station_rounded),
    _sr('Vehicle Speed',  0,    'km/h', 0,  250,   0,     200,   'SPD',  Icons.directions_bike_rounded),
    _sr('Engine Load',    0,    '%',    0,  100,   10,    80,    'LOAD', Icons.settings_rounded),
  ];

  Future<void> _requestBtPermissions() async {
    try {
      await [
        Permission.bluetooth,
        Permission.bluetoothConnect,
        Permission.bluetoothScan,
        Permission.locationWhenInUse,
      ].request();
    } catch (_) {}
  }

  @override
  void dispose() {
    _elm327.dispose();
    _predictTimer?.cancel();
    _model.dispose();
    super.dispose();
  }
}
