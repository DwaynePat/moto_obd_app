import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

// ─── Fault Severity ──────────────────────────────────────────────────────────

enum FaultSeverity { critical, moderate, minor }

extension FaultSeverityExt on FaultSeverity {
  String get label {
    switch (this) {
      case FaultSeverity.critical: return 'CRITICAL';
      case FaultSeverity.moderate: return 'MODERATE';
      case FaultSeverity.minor:    return 'MINOR';
    }
  }

  Color get color {
    switch (this) {
      case FaultSeverity.critical: return AppTheme.criticalColor;
      case FaultSeverity.moderate: return AppTheme.moderateColor;
      case FaultSeverity.minor:    return AppTheme.minorColor;
    }
  }

  IconData get icon {
    switch (this) {
      case FaultSeverity.critical: return Icons.warning_rounded;
      case FaultSeverity.moderate: return Icons.error_outline_rounded;
      case FaultSeverity.minor:    return Icons.info_outline_rounded;
    }
  }
}

// ─── Repair Step ─────────────────────────────────────────────────────────────

class RepairStep {
  final int stepNumber;
  final String instruction;
  final String? toolRequired;
  final bool requiresProfessional;
  final String estimatedTime;

  const RepairStep({
    required this.stepNumber,
    required this.instruction,
    this.toolRequired,
    required this.requiresProfessional,
    required this.estimatedTime,
  });
}

// ─── DTC ─────────────────────────────────────────────────────────────────────

class DiagnosticTroubleCode {
  final String code;
  final String description;
  final FaultSeverity severity;
  final String rootCause;
  final double confidence;
  final List<RepairStep> repairSteps;
  final String systemCategory;
  final bool requiresProfessional;
  final DateTime detectedAt;

  const DiagnosticTroubleCode({
    required this.code,
    required this.description,
    required this.severity,
    required this.rootCause,
    required this.confidence,
    required this.repairSteps,
    required this.systemCategory,
    required this.requiresProfessional,
    required this.detectedAt,
  });
}

// ─── Sensor Reading ──────────────────────────────────────────────────────────

class SensorReading {
  final String name;
  final double value;
  final String unit;
  final double minValue;
  final double maxValue;
  final double normalMin;
  final double normalMax;
  final String shortLabel;
  final IconData icon;

  const SensorReading({
    required this.name,
    required this.value,
    required this.unit,
    required this.minValue,
    required this.maxValue,
    required this.normalMin,
    required this.normalMax,
    required this.shortLabel,
    required this.icon,
  });

  bool get isNormal  => value >= normalMin && value <= normalMax;
  bool get isCritical=> value < normalMin * 0.85 || value > normalMax * 1.15;

  Color get statusColor {
    if (isCritical) return AppTheme.criticalColor;
    if (!isNormal)  return AppTheme.moderateColor;
    return AppTheme.minorColor;
  }

  double get normalizedValue =>
      ((value - minValue) / (maxValue - minValue)).clamp(0.0, 1.0);
}

// ─── Maintenance ─────────────────────────────────────────────────────────────

enum MaintenanceStatus { overdue, due, upcoming, ok }

extension MaintenanceStatusExt on MaintenanceStatus {
  Color get color {
    switch (this) {
      case MaintenanceStatus.overdue:  return AppTheme.criticalColor;
      case MaintenanceStatus.due:      return AppTheme.moderateColor;
      case MaintenanceStatus.upcoming: return AppTheme.accentBlue;
      case MaintenanceStatus.ok:       return AppTheme.minorColor;
    }
  }

  String get label {
    switch (this) {
      case MaintenanceStatus.overdue:  return 'OVERDUE';
      case MaintenanceStatus.due:      return 'DUE NOW';
      case MaintenanceStatus.upcoming: return 'UPCOMING';
      case MaintenanceStatus.ok:       return 'OK';
    }
  }
}

class MaintenanceItem {
  final String name;
  final String description;
  final int dueInKm;
  final MaintenanceStatus status;
  final int healthPercent;
  final IconData icon;
  final String gruPrediction;

  const MaintenanceItem({
    required this.name,
    required this.description,
    required this.dueInKm,
    required this.status,
    required this.healthPercent,
    required this.icon,
    required this.gruPrediction,
  });
}

// ─── Connection ──────────────────────────────────────────────────────────────

enum ConnectionStatus { disconnected, scanning, connecting, connected }

class OBDConnection {
  final ConnectionStatus status;
  final String? deviceName;
  final String? deviceAddress;
  final int? signalStrength;
  final String? protocol;
  final double? voltage;

  const OBDConnection({
    required this.status,
    this.deviceName,
    this.deviceAddress,
    this.signalStrength,
    this.protocol,
    this.voltage,
  });
}
