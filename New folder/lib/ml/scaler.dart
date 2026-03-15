import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class StandardScaler {
  final List<String> features;
  final List<double> mean;
  final List<double> scale;

  const StandardScaler({
    required this.features,
    required this.mean,
    required this.scale,
  });

  static Future<StandardScaler> fromAsset(String assetPath) async {
    final raw = await rootBundle.loadString(assetPath);
    final map = json.decode(raw) as Map<String, dynamic>;

    final features = (map['features'] as List).map((e) => e.toString()).toList();
    final mean  = (map['mean']  as List).map((e) => (e as num).toDouble()).toList();
    final scale = (map['scale'] as List).map((e) => (e as num).toDouble()).toList();

    if (features.length != mean.length || mean.length != scale.length) {
      throw Exception('scaler.json: feature/mean/scale lengths do not match');
    }

    return StandardScaler(features: features, mean: mean, scale: scale);
  }

  List<double> transform(List<double> x) {
    if (x.length != mean.length) {
      throw Exception(
          'Scaler.transform: got ${x.length} features, expected ${mean.length}');
    }
    final out = List<double>.filled(x.length, 0.0);
    for (int i = 0; i < x.length; i++) {
      final s = scale[i] == 0.0 ? 1.0 : scale[i];
      out[i] = (x[i] - mean[i]) / s;
    }
    return out;
  }
}
