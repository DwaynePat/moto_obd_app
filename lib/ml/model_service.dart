import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'scaler.dart';

/// GRU Model Service
/// Model shape: input [1,5,7] → output [1,1] binary probability
class GRUModelService {
  Interpreter? _interpreter;
  StandardScaler? _scaler;

  final int seqLen;
  final int featureCount;
  late List<List<double>> _sequence;

  GRUModelService({required this.seqLen, required this.featureCount}) {
    _sequence = List.generate(
      seqLen,
      (_) => List.filled(featureCount, 0.0),
    );
  }

  bool get isLoaded => _interpreter != null && _scaler != null;

  Future<void> load({
    String modelAsset  = 'assets/model/maintenance_model.tflite',
    String scalerAsset = 'assets/model/scaler.json',
  }) async {
    try {
      _interpreter = await Interpreter.fromAsset(modelAsset);
      _scaler      = await StandardScaler.fromAsset(scalerAsset);

      if (_scaler!.mean.length != featureCount) {
        throw Exception(
            'Scaler has ${_scaler!.mean.length} features, model expects $featureCount');
      }
      clearSequence();
      debugPrint('[GRU] Model loaded — seqLen=$seqLen featureCount=$featureCount');
    } catch (e) {
      debugPrint('[GRU] Load error: $e');
      _interpreter = null;
      _scaler      = null;
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _scaler      = null;
  }

  void clearSequence() {
    for (int i = 0; i < seqLen; i++) {
      for (int j = 0; j < featureCount; j++) {
        _sequence[i][j] = 0.0;
      }
    }
  }

  void addFrameRaw(List<double> rawFeatures) {
    if (rawFeatures.length != featureCount) return;
    for (int i = 0; i < seqLen - 1; i++) {
      _sequence[i] = _sequence[i + 1];
    }
    _sequence[seqLen - 1] = List<double>.from(rawFeatures);
  }

  /// Returns [probability 0..1]. Returns [0.0] if model not loaded.
  List<double> predict() {
    if (!isLoaded) return [0.0];
    try {
      final normalizedSeq =
          List.generate(seqLen, (i) => _scaler!.transform(_sequence[i]));
      final input  = [normalizedSeq];
      final output = [[0.0]];
      _interpreter!.run(input, output);
      return [clamp01(output[0][0])];
    } catch (e) {
      debugPrint('[GRU] Inference error: $e');
      return [0.0];
    }
  }

  String riskLabelFromProb(double p) {
    if (p >= 0.80) return 'HIGH';
    if (p >= 0.50) return 'MEDIUM';
    return 'LOW';
  }

  double clamp01(double v) => max(0.0, min(1.0, v));
}
