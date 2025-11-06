class ScoreModel {
  final double footTraffic;
  final double safety;
  final double competition;
  final double accessibility;
  ScoreModel({
    required this.footTraffic,
    required this.safety,
    required this.competition,
    required this.accessibility,
  });
  factory ScoreModel.fromJson(Map<String, dynamic> json) {
    return ScoreModel(
      footTraffic: (json['footTraffic'] ?? 0.0).toDouble(),
      safety: (json['safety'] ?? 0.0).toDouble(),
      competition: (json['competition'] ?? 0.0).toDouble(),
      accessibility: (json['accessibility'] ?? 0.0).toDouble(),
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'footTraffic': footTraffic,
      'safety': safety,
      'competition': competition,
      'accessibility': accessibility,
    };
  }
  double get geoScore {
    return (footTraffic * 0.30) +
        (safety * 0.20) +
        (competition * 0.25) +
        (accessibility * 0.25);
  }
  List<double> get allScores => [footTraffic, safety, competition, accessibility];
  double get consistencyScore {
    final mean = (footTraffic + safety + competition + accessibility) / 4;
    final variance = allScores
            .map((score) => (score - mean) * (score - mean))
            .reduce((a, b) => a + b) /
        allScores.length;
    final stdDev = variance < 0 ? 0.0 : variance;
    return (100 - (stdDev * 2)).clamp(0.0, 100.0);
  }
  ScoreModel copyWith({
    double? footTraffic,
    double? safety,
    double? competition,
    double? accessibility,
  }) {
    return ScoreModel(
      footTraffic: footTraffic ?? this.footTraffic,
      safety: safety ?? this.safety,
      competition: competition ?? this.competition,
      accessibility: accessibility ?? this.accessibility,
    );
  }
  @override
  String toString() {
    return 'ScoreModel(footTraffic: $footTraffic, safety: $safety, competition: $competition, accessibility: $accessibility, geoScore: $geoScore)';
  }
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScoreModel &&
        other.footTraffic == footTraffic &&
        other.safety == safety &&
        other.competition == competition &&
        other.accessibility == accessibility;
  }
  @override
  int get hashCode {
    return footTraffic.hashCode ^
        safety.hashCode ^
        competition.hashCode ^
        accessibility.hashCode;
  }
}
class MetaScoreModel {
  final double geoScore;
  final double consistencyScore;
  final double dataQuality;
  final double confidenceLevel;
  MetaScoreModel({
    required this.geoScore,
    required this.consistencyScore,
    required this.dataQuality,
    required this.confidenceLevel,
  });
  factory MetaScoreModel.fromJson(Map<String, dynamic> json) {
    return MetaScoreModel(
      geoScore: (json['geoScore'] ?? 0.0).toDouble(),
      consistencyScore: (json['consistencyScore'] ?? 0.0).toDouble(),
      dataQuality: (json['dataQuality'] ?? 0.0).toDouble(),
      confidenceLevel: (json['confidenceLevel'] ?? 0.0).toDouble(),
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'geoScore': geoScore,
      'consistencyScore': consistencyScore,
      'dataQuality': dataQuality,
      'confidenceLevel': confidenceLevel,
    };
  }
  MetaScoreModel copyWith({
    double? geoScore,
    double? consistencyScore,
    double? dataQuality,
    double? confidenceLevel,
  }) {
    return MetaScoreModel(
      geoScore: geoScore ?? this.geoScore,
      consistencyScore: consistencyScore ?? this.consistencyScore,
      dataQuality: dataQuality ?? this.dataQuality,
      confidenceLevel: confidenceLevel ?? this.confidenceLevel,
    );
  }
}