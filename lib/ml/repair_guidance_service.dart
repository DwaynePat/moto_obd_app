import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/models.dart';

class RepairGuidanceService {
  Map<String, List<RepairStep>> _guidance = const {};
  bool _loaded = false;

  Future<void> loadOnce(
      {String assetPath = 'assets/ml/repair_guidance.json'}) async {
    if (_loaded) return;
    try {
      final raw    = await rootBundle.loadString(assetPath);
      final map    = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, List<RepairStep>>{};

      for (final entry in map.entries) {
        final steps = (entry.value as List).map((e) {
          final m = (e as Map).cast<String, dynamic>();
          return RepairStep(
            stepNumber:          (m['stepNumber'] ?? 0) as int,
            instruction:         (m['instruction'] ?? '') as String,
            toolRequired:        m['toolRequired'] as String?,
            requiresProfessional:(m['requiresProfessional'] ?? false) as bool,
            estimatedTime:       (m['estimatedTime'] ?? '') as String,
          );
        }).toList(growable: false);
        result[entry.key] = steps;
      }

      _guidance = result;
      _loaded   = true;
    } catch (e) {
      _loaded = true; // prevent retry loops
    }
  }

  List<RepairStep> stepsForSeverity(FaultSeverity severity) {
    final key = switch (severity) {
      FaultSeverity.minor    => 'Minor',
      FaultSeverity.moderate => 'Moderate',
      FaultSeverity.critical => 'Critical',
    };
    return _guidance[key] ?? const [];
  }
}
