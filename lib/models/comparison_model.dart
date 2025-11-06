import 'report_model.dart';
class LocationComparison {
  final String id;
  final String? userId;
  final String title;
  final String? description;
  final List<ReportModel> locations;
  final DateTime createdAt;
  final DateTime updatedAt;
  LocationComparison({
    required this.id,
    this.userId,
    required this.title,
    this.description,
    required this.locations,
    required this.createdAt,
    required this.updatedAt,
  });
  factory LocationComparison.fromJson(Map<String, dynamic> json) {
    return LocationComparison(
      id: json['id'] as String,
      userId: json['user_id'] as String?,
      title: json['title'] as String,
      description: json['description'] as String?,
      locations: (json['locations'] as List?)
              ?.map((loc) => ReportModel.fromJson(loc as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'location_ids': locations.map((loc) => loc.id).toList(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
  ReportModel? get bestLocation {
    if (locations.isEmpty) return null;
    return locations.reduce((a, b) =>
      a.meta.geoScore > b.meta.geoScore ? a : b
    );
  }
  ReportModel? get worstLocation {
    if (locations.isEmpty) return null;
    return locations.reduce((a, b) =>
      a.meta.geoScore < b.meta.geoScore ? a : b
    );
  }
  double get averageGeoScore {
    if (locations.isEmpty) return 0.0;
    final total = locations.fold<double>(
      0.0,
      (sum, loc) => sum + loc.meta.geoScore,
    );
    return total / locations.length;
  }
  ComparisonStats getFactorStats(String factor) {
    if (locations.isEmpty) {
      return ComparisonStats(
        min: 0,
        max: 0,
        average: 0,
        range: 0,
      );
    }
    final values = locations.map((loc) {
      switch (factor) {
        case 'footTraffic':
          return loc.factors.footTraffic;
        case 'safety':
          return loc.factors.safety;
        case 'competition':
          return loc.factors.competition;
        case 'accessibility':
          return loc.factors.accessibility;
        default:
          return 0.0;
      }
    }).toList();
    final min = values.reduce((a, b) => a < b ? a : b);
    final max = values.reduce((a, b) => a > b ? a : b);
    final average = values.reduce((a, b) => a + b) / values.length;
    return ComparisonStats(
      min: min,
      max: max,
      average: average,
      range: max - min,
    );
  }
  ReportModel? getFactorWinner(String factor) {
    if (locations.isEmpty) return null;
    return locations.reduce((a, b) {
      final aValue = _getFactorValue(a, factor);
      final bValue = _getFactorValue(b, factor);
      return aValue > bValue ? a : b;
    });
  }
  double _getFactorValue(ReportModel report, String factor) {
    switch (factor) {
      case 'footTraffic':
        return report.factors.footTraffic;
      case 'safety':
        return report.factors.safety;
      case 'competition':
        return report.factors.competition;
      case 'accessibility':
        return report.factors.accessibility;
      case 'geoScore':
        return report.meta.geoScore;
      default:
        return 0.0;
    }
  }
  bool isWinner(ReportModel location) {
    return bestLocation?.id == location.id;
  }
  int getRank(ReportModel location) {
    final sorted = [...locations]..sort(
      (a, b) => b.meta.geoScore.compareTo(a.meta.geoScore),
    );
    return sorted.indexWhere((loc) => loc.id == location.id) + 1;
  }
  LocationComparison copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    List<ReportModel>? locations,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return LocationComparison(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      locations: locations ?? this.locations,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
  @override
  String toString() {
    return 'LocationComparison(id: $id, title: $title, locations: ${locations.length})';
  }
}
class ComparisonStats {
  final double min;
  final double max;
  final double average;
  final double range;
  ComparisonStats({
    required this.min,
    required this.max,
    required this.average,
    required this.range,
  });
  @override
  String toString() {
    return 'ComparisonStats(min: ${min.toStringAsFixed(1)}, max: ${max.toStringAsFixed(1)}, avg: ${average.toStringAsFixed(1)})';
  }
}