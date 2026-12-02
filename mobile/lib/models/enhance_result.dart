class QualityScores {
  final int brightness;
  final int contrast;
  final int noise;
  final int colorCast;
  final int sharpness;
  final int overall;

  QualityScores({
    required this.brightness,
    required this.contrast,
    required this.noise,
    required this.colorCast,
    required this.sharpness,
    required this.overall,
  });

  factory QualityScores.fromJson(Map<String, dynamic> json) {
    return QualityScores(
      brightness: json['brightness'] as int,
      contrast: json['contrast'] as int,
      noise: json['noise'] as int,
      colorCast: json['color_cast'] as int,
      sharpness: json['sharpness'] as int,
      overall: json['overall'] as int,
    );
  }
}

class SpeedData {
  final double pythonMs;
  final double? rustMs;
  final String? speedup;

  SpeedData({
    required this.pythonMs,
    this.rustMs,
    this.speedup,
  });

  factory SpeedData.fromJson(Map<String, dynamic> json) {
    return SpeedData(
      pythonMs: (json['python_ms'] as num).toDouble(),
      rustMs: json['rust_ms'] != null ? (json['rust_ms'] as num).toDouble() : null,
      speedup: json['speedup'] as String?,
    );
  }
}

class EnhanceResult {
  final String enhancedImageBase64;
  final QualityScores beforeScores;
  final QualityScores afterScores;
  final List<String> appliedFixes;
  final SpeedData speed;

  EnhanceResult({
    required this.enhancedImageBase64,
    required this.beforeScores,
    required this.afterScores,
    required this.appliedFixes,
    required this.speed,
  });

  factory EnhanceResult.fromJson(Map<String, dynamic> json) {
    return EnhanceResult(
      enhancedImageBase64: json['enhanced_image'] as String,
      beforeScores: QualityScores.fromJson(json['scores']['before']),
      afterScores: QualityScores.fromJson(json['scores']['after']),
      appliedFixes: List<String>.from(json['applied_fixes']),
      speed: SpeedData.fromJson(json['speed']),
    );
  }
}
