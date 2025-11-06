import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/report_model.dart';
import 'supabase_service.dart';
class TrendService {
  static TrendService? _instance;
  TrendService._();
  static TrendService get instance {
    _instance ??= TrendService._();
    return _instance!;
  }
  static SupabaseClient get _client => SupabaseService.client;
  Future<List<ReportModel>> getLocationHistory({
    required double latitude,
    required double longitude,
    String? businessType,
    int limit = 10,
  }) async {
    try {
      final latDelta = 0.005; // ~550m at equator
      final lngDelta = 0.005;
      var query = _client
          .from('analysis_history')
          .select()
          .gte('latitude', latitude - latDelta)
          .lte('latitude', latitude + latDelta)
          .gte('longitude', longitude - lngDelta)
          .lte('longitude', longitude + lngDelta);
      if (businessType != null) {
        query = query.eq('business_type', businessType);
      }
      final response = await query
          .order('created_at', ascending: true)
          .limit(limit);
      return response.map((json) => ReportModel.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch location history: $e');
    }
  }
  Future<List<ReportModel>> getUserHistory({
    required String userId,
    int limit = 50,
  }) async {
    try {
      final response = await _client
          .from('analysis_history')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .limit(limit);
      return response.map((json) => ReportModel.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to fetch user history: $e');
    }
  }
  TrendStats calculateTrendStats(List<ReportModel> history) {
    if (history.isEmpty) {
      return TrendStats.empty();
    }
    if (history.length == 1) {
      return TrendStats(
        averageScore: history.first.meta.geoScore,
        minScore: history.first.meta.geoScore,
        maxScore: history.first.meta.geoScore,
        scoreChange: 0,
        trendDirection: TrendDirection.stable,
        dataPoints: 1,
      );
    }
    final sorted = List<ReportModel>.from(history)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final scores = sorted.map((r) => r.meta.geoScore).toList();
    final avgScore = scores.reduce((a, b) => a + b) / scores.length;
    final minScore = scores.reduce((a, b) => a < b ? a : b);
    final maxScore = scores.reduce((a, b) => a > b ? a : b);
    final midpoint = scores.length ~/ 2;
    final firstHalf = scores.sublist(0, midpoint);
    final secondHalf = scores.sublist(midpoint);
    final firstAvg = firstHalf.reduce((a, b) => a + b) / firstHalf.length;
    final secondAvg = secondHalf.reduce((a, b) => a + b) / secondHalf.length;
    final scoreChange = secondAvg - firstAvg;
    TrendDirection direction;
    if (scoreChange > 5) {
      direction = TrendDirection.improving;
    } else if (scoreChange < -5) {
      direction = TrendDirection.declining;
    } else {
      direction = TrendDirection.stable;
    }
    return TrendStats(
      averageScore: avgScore,
      minScore: minScore,
      maxScore: maxScore,
      scoreChange: scoreChange,
      trendDirection: direction,
      dataPoints: scores.length,
    );
  }
  Map<String, FactorTrend> getFactorTrends(List<ReportModel> history) {
    if (history.isEmpty) {
      return {};
    }
    final sorted = List<ReportModel>.from(history)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return {
      'footTraffic': _calculateFactorTrend(
        sorted.map((r) => r.factors.footTraffic).toList(),
      ),
      'safety': _calculateFactorTrend(
        sorted.map((r) => r.factors.safety).toList(),
      ),
      'competition': _calculateFactorTrend(
        sorted.map((r) => r.factors.competition).toList(),
      ),
      'accessibility': _calculateFactorTrend(
        sorted.map((r) => r.factors.accessibility).toList(),
      ),
    };
  }
  FactorTrend _calculateFactorTrend(List<double> values) {
    if (values.isEmpty) {
      return FactorTrend(average: 0, change: 0, direction: TrendDirection.stable);
    }
    final avg = values.reduce((a, b) => a + b) / values.length;
    if (values.length == 1) {
      return FactorTrend(average: avg, change: 0, direction: TrendDirection.stable);
    }
    final change = values.last - values.first;
    TrendDirection direction;
    if (change > 5) {
      direction = TrendDirection.improving;
    } else if (change < -5) {
      direction = TrendDirection.declining;
    } else {
      direction = TrendDirection.stable;
    }
    return FactorTrend(
      average: avg,
      change: change,
      direction: direction,
    );
  }
  bool hasSignificantChange(List<ReportModel> history, {double threshold = 15}) {
    if (history.length < 2) return false;
    final sorted = List<ReportModel>.from(history)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final latest = sorted.last.meta.geoScore;
    final previous = sorted[sorted.length - 2].meta.geoScore;
    return (latest - previous).abs() >= threshold;
  }
}
class TrendStats {
  final double averageScore;
  final double minScore;
  final double maxScore;
  final double scoreChange;
  final TrendDirection trendDirection;
  final int dataPoints;
  TrendStats({
    required this.averageScore,
    required this.minScore,
    required this.maxScore,
    required this.scoreChange,
    required this.trendDirection,
    required this.dataPoints,
  });
  factory TrendStats.empty() {
    return TrendStats(
      averageScore: 0,
      minScore: 0,
      maxScore: 0,
      scoreChange: 0,
      trendDirection: TrendDirection.stable,
      dataPoints: 0,
    );
  }
  String get trendDescription {
    switch (trendDirection) {
      case TrendDirection.improving:
        return 'Improving (+${scoreChange.toStringAsFixed(1)})';
      case TrendDirection.declining:
        return 'Declining (${scoreChange.toStringAsFixed(1)})';
      case TrendDirection.stable:
        return 'Stable';
    }
  }
}
class FactorTrend {
  final double average;
  final double change;
  final TrendDirection direction;
  FactorTrend({
    required this.average,
    required this.change,
    required this.direction,
  });
}
enum TrendDirection {
  improving,
  declining,
  stable,
}