/// Maps live sensor readings to the 7-feature vector expected by the model.
/// Model input shape: [1, 5, 7] — batch=1, seqLen=5, features=7
/// Feature order matches scaler.json exactly.
class FeatureMapper {
  static const List<String> featureOrder = [
    'rpm',
    'speed',
    'throttle',
    'engine_load',
    'coolant_temp',
    'battery_voltage',
    'fuel_trim',
  ];

  static List<double> toVector({
    double? rpm,
    double? speed,
    double? throttle,
    double? engineLoad,
    double? coolantTemp,
    double? batteryVoltage,
    double? fuelTrim,
    // Extra params accepted but unused — keeps call-site stable
    double? intakeAirTemp,
    double? map,
    double? maf,
  }) {
    return <double>[
      rpm            ?? 0.0,
      speed          ?? 0.0,
      throttle       ?? 0.0,
      engineLoad     ?? 0.0,
      coolantTemp    ?? 0.0,
      batteryVoltage ?? 12.0,
      fuelTrim       ?? 0.0,
    ];
  }
}
