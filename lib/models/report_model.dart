import 'location_model.dart';
import 'score_model.dart';
class ReportModel {
  final String id;
  final LocationModel location;
  final ScoreModel factors;
  final MetaScoreModel meta;
  final AIInsightModel? aiInsight;
  final DateTime createdAt;
  ReportModel({
    required this.id,
    required this.location,
    required this.factors,
    required this.meta,
    this.aiInsight,
    required this.createdAt,
  });
  factory ReportModel.fromJson(Map<String, dynamic> json) {
    return ReportModel(
      id: json['id'] as String? ?? '',
      location: LocationModel.fromJson(json['location'] as Map<String, dynamic>),
      factors: ScoreModel.fromJson(json['factors'] as Map<String, dynamic>),
      meta: MetaScoreModel.fromJson(json['meta'] as Map<String, dynamic>),
      aiInsight: json['aiInsight'] != null
          ? AIInsightModel.fromJson(json['aiInsight'] as Map<String, dynamic>)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'location': location.toJson(),
      'factors': factors.toJson(),
      'meta': meta.toJson(),
      'aiInsight': aiInsight?.toJson(),
      'createdAt': createdAt.toIso8601String(),
    };
  }
  ReportModel copyWith({
    String? id,
    LocationModel? location,
    ScoreModel? factors,
    MetaScoreModel? meta,
    AIInsightModel? aiInsight,
    DateTime? createdAt,
  }) {
    return ReportModel(
      id: id ?? this.id,
      location: location ?? this.location,
      factors: factors ?? this.factors,
      meta: meta ?? this.meta,
      aiInsight: aiInsight ?? this.aiInsight,
      createdAt: createdAt ?? this.createdAt,
    );
  }
  @override
  String toString() {
    return 'ReportModel(id: $id, location: $location, geoScore: ${meta.geoScore})';
  }
}
class AIInsightModel {
  final String summary;
  final List<String> recommendations;
  final List<String> bestFitBusinesses;
  final List<String>? strengths;
  final List<String>? weaknesses;
  final List<String>? marketingTips;
  AIInsightModel({
    required this.summary,
    required this.recommendations,
    required this.bestFitBusinesses,
    this.strengths,
    this.weaknesses,
    this.marketingTips,
  });
  factory AIInsightModel.fromJson(Map<String, dynamic> json) {
    return AIInsightModel(
      summary: json['summary'] as String? ?? '',
      recommendations: (json['recommendations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      bestFitBusinesses: (json['bestFitBusinesses'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      strengths: (json['strengths'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList(),
      weaknesses: (json['weaknesses'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList(),
      marketingTips: (json['marketingTips'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList(),
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'summary': summary,
      'recommendations': recommendations,
      'bestFitBusinesses': bestFitBusinesses,
      if (strengths != null) 'strengths': strengths,
      if (weaknesses != null) 'weaknesses': weaknesses,
      if (marketingTips != null) 'marketingTips': marketingTips,
    };
  }
  AIInsightModel copyWith({
    String? summary,
    List<String>? recommendations,
    List<String>? bestFitBusinesses,
    List<String>? strengths,
    List<String>? weaknesses,
    List<String>? marketingTips,
  }) {
    return AIInsightModel(
      summary: summary ?? this.summary,
      recommendations: recommendations ?? this.recommendations,
      bestFitBusinesses: bestFitBusinesses ?? this.bestFitBusinesses,
      strengths: strengths ?? this.strengths,
      weaknesses: weaknesses ?? this.weaknesses,
      marketingTips: marketingTips ?? this.marketingTips,
    );
  }
}