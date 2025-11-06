import 'dart:math';
import '../models/location_model.dart';
import '../models/score_model.dart';
import '../models/report_model.dart';
import 'supabase_service.dart';
import 'gemini_service.dart';
import 'cache_service.dart';
import 'package:uuid/uuid.dart';
class ScoreService {
  static ScoreService? _instance;
  ScoreService._();
  static ScoreService get instance {
    _instance ??= ScoreService._();
    return _instance!;
  }
  final _random = Random();
  final _uuid = const Uuid();
  final _supabaseService = SupabaseService.instance;
  final _geminiService = GeminiService.instance;
  final _cacheService = CacheService.instance;
  Future<ReportModel> generateAnalysisWithAI(
    LocationModel location, {
    bool useCache = true,
  }) async {
    final startTime = DateTime.now();
    try {
      if (useCache && location.businessType != null) {
        print('🔍 Checking cache...');
        final cached = await _cacheService.getCachedAnalysis(
          lat: location.latitude,
          lng: location.longitude,
          businessType: location.businessType!,
        );
        if (cached != null) {
          final duration = DateTime.now().difference(startTime);
          print('✅ Cache hit! Analysis returned in ${duration.inMilliseconds}ms');
          return cached;
        }
        print('❌ Cache miss, generating fresh analysis...');
      }
      print('🤖 Generating AI-enhanced analysis...');
      final report = await _geminiService.generateAIAnalysis(location);
      final duration = DateTime.now().difference(startTime);
      print('✅ AI-enhanced analysis complete in ${duration.inMilliseconds}ms');
      if (useCache && location.businessType != null) {
        await _cacheService.cacheAnalysis(report: report);
      }
      return report;
    } catch (e) {
      print('⚠️ AI analysis unavailable, falling back to standard analysis: $e');
      return await generateAnalysis(location, useCache: useCache);
    }
  }
  Future<ReportModel> generateAnalysis(
    LocationModel location, {
    bool useCache = true,
  }) async {
    final startTime = DateTime.now();
    try {
      if (useCache && location.businessType != null) {
        print('🔍 Checking cache...');
        final cached = await _cacheService.getCachedAnalysis(
          lat: location.latitude,
          lng: location.longitude,
          businessType: location.businessType!,
        );
        if (cached != null) {
          final duration = DateTime.now().difference(startTime);
          print('✅ Cache hit! Analysis returned in ${duration.inMilliseconds}ms');
          return cached;
        }
        print('❌ Cache miss, generating fresh analysis...');
      }
      print('🔄 Calling Supabase Edge Function for real analysis...');
      final response = await _supabaseService.callEdgeFunction(
        'analyze-location',
        {
          'lat': location.latitude,
          'lng': location.longitude,
          'businessType': location.businessType,
        },
      );
      print('✅ Received real analysis data from Edge Function');
      final locationData = response['location'] as Map<String, dynamic>;
      final factorsData = response['factors'] as Map<String, dynamic>;
      final metaData = response['meta'] as Map<String, dynamic>;
      final factors = ScoreModel.fromJson(factorsData);
      final meta = MetaScoreModel.fromJson(metaData);
      final updatedLocation = location.copyWith(
        address: locationData['address'] as String?,
      );
      final aiInsight = _generateMockAIInsight(factors, location.businessType);
      final report = ReportModel(
        id: _uuid.v4(),
        location: updatedLocation,
        factors: factors,
        meta: meta,
        aiInsight: aiInsight,
        createdAt: DateTime.now(),
      );
      final duration = DateTime.now().difference(startTime);
      print('✅ Analysis complete in ${duration.inMilliseconds}ms');
      if (useCache && location.businessType != null) {
        await _cacheService.cacheAnalysis(report: report);
      }
      return report;
    } catch (e) {
      print('⚠️ Edge Function unavailable, using mock data: $e');
      return await generateMockAnalysis(location);
    }
  }
  Future<ReportModel> generateMockAnalysis(LocationModel location) async {
    print('ℹ️ Generating mock analysis...');
    await Future.delayed(const Duration(seconds: 2));
    final baseScore = 50 + _random.nextInt(40).toDouble();
    final variation = 15.0;
    final footTraffic = _clampScore(baseScore + _random.nextDouble() * variation - variation / 2);
    final safety = _clampScore(baseScore + _random.nextDouble() * variation - variation / 2);
    final competition = _clampScore(baseScore + _random.nextDouble() * variation - variation / 2);
    final accessibility = _clampScore(baseScore + _random.nextDouble() * variation - variation / 2);
    final factors = ScoreModel(
      footTraffic: footTraffic,
      safety: safety,
      competition: competition,
      accessibility: accessibility,
    );
    final geoScore = factors.geoScore;
    final consistencyScore = _calculateConsistencyScore([
      footTraffic,
      safety,
      competition,
      accessibility,
    ]);
    final mockPOICount = 30 + _random.nextInt(40);
    final dataQuality = (mockPOICount / 50) * 100;
    final confidenceLevel = (consistencyScore + dataQuality) / 2;
    final meta = MetaScoreModel(
      geoScore: geoScore,
      consistencyScore: consistencyScore,
      dataQuality: _clampScore(dataQuality),
      confidenceLevel: _clampScore(confidenceLevel),
    );
    final aiInsight = _generateMockAIInsight(factors, location.businessType);
    return ReportModel(
      id: _uuid.v4(),
      location: location,
      factors: factors,
      meta: meta,
      aiInsight: aiInsight,
      createdAt: DateTime.now(),
    );
  }
  double _calculateConsistencyScore(List<double> scores) {
    if (scores.isEmpty) return 0.0;
    final mean = scores.reduce((a, b) => a + b) / scores.length;
    final variance = scores
            .map((score) => pow(score - mean, 2))
            .reduce((a, b) => a + b) /
        scores.length;
    final stdDev = sqrt(variance);
    return _clampScore(100 - (stdDev * 2));
  }
  double _clampScore(double score) {
    return score.clamp(0.0, 100.0);
  }
  AIInsightModel _generateMockAIInsight(
      ScoreModel factors, String? businessType) {
    final geoScore = factors.geoScore;
    final businessLabel = businessType?.replaceAll('_', ' ') ?? 'business';
    String summary;
    if (geoScore >= 80) {
      summary =
          'Excellent location for a $businessLabel. High foot traffic and strong accessibility make this a premium spot with great business potential.';
    } else if (geoScore >= 70) {
      summary =
          'Very good location with solid fundamentals. Strong accessibility and decent foot traffic provide good foundation for a $businessLabel.';
    } else if (geoScore >= 60) {
      summary =
          'Good location with moderate potential. Balanced factors suggest steady business opportunity for a $businessLabel.';
    } else if (geoScore >= 50) {
      summary =
          'Fair location with some challenges. Competition and accessibility factors need attention for a $businessLabel.';
    } else {
      summary =
          'Below average location. Multiple factors need improvement. Consider alternative locations or significant marketing investment.';
    }
    List<String> recommendations = [];
    if (factors.footTraffic < 60) {
      recommendations.add(
          'Increase visibility with outdoor signage and street-level marketing');
      recommendations.add('Partner with nearby high-traffic businesses');
    }
    if (factors.safety < 60) {
      recommendations.add('Improve evening lighting and security measures');
      recommendations.add('Join local business improvement area programs');
    }
    if (factors.competition < 60) {
      recommendations.add('Differentiate with unique offerings or services');
      recommendations
          .add('Focus on niche market to avoid direct competition');
    }
    if (factors.accessibility < 60) {
      recommendations.add('Highlight proximity to nearest transit in marketing');
      recommendations.add('Provide clear parking or access information');
    }
    if (recommendations.isEmpty) {
      recommendations.add('Leverage high foot traffic with window displays');
      recommendations.add('Build strong online presence to complement location');
    }
    List<String> bestFitBusinesses = [];
    if (factors.footTraffic >= 70) {
      bestFitBusinesses.addAll(['Café', 'Quick Service Restaurant', 'Retail']);
    }
    if (factors.accessibility >= 70) {
      bestFitBusinesses.addAll(['Convenience Store', 'Pharmacy', 'Gym']);
    }
    if (factors.competition < 50) {
      bestFitBusinesses
          .addAll(['Specialty Store', 'Service Business', 'Salon']);
    }
    bestFitBusinesses = bestFitBusinesses.toSet().toList();
    if (bestFitBusinesses.length < 3) {
      bestFitBusinesses
          .addAll(['Co-working Space', 'Boutique', 'Professional Office']);
    }
    return AIInsightModel(
      summary: summary,
      recommendations: recommendations.take(4).toList(),
      bestFitBusinesses: bestFitBusinesses.take(5).toList(),
    );
  }
  bool isValidLocation(LocationModel location) {
    return location.latitude >= -90 &&
        location.latitude <= 90 &&
        location.longitude >= -180 &&
        location.longitude <= 180;
  }
  double calculateDataQuality(int poiCount) {
    return _clampScore((poiCount / 50) * 100);
  }
}