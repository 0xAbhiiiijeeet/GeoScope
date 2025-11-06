import 'supabase_service.dart';
import '../models/location_model.dart';
import '../models/report_model.dart';
class GeminiService {
  static GeminiService? _instance;
  final _supabaseService = SupabaseService.instance;
  GeminiService._();
  static GeminiService get instance {
    _instance ??= GeminiService._();
    return _instance!;
  }
  Future<ReportModel> generateAIAnalysis(LocationModel location) async {
    try {
      print('🤖 Calling analyze-with-ai Edge Function for AI-enhanced analysis...');
      final response = await _supabaseService.callEdgeFunction(
        'analyze-with-ai',
        {
          'lat': location.latitude,
          'lng': location.longitude,
          'businessType': location.businessType,
        },
      );
      print('✅ Received AI-enhanced analysis from Gemini');
      final locationData = response['location'] as Map<String, dynamic>;
      final factorsData = response['factors'] as Map<String, dynamic>;
      final metaData = response['meta'] as Map<String, dynamic>;
      final aiInsightData = response['aiInsight'] as Map<String, dynamic>?;
      final updatedLocation = location.copyWith(
        address: locationData['address'] as String?,
      );
      return ReportModel.fromJson({
        'id': response['id'] ?? '',
        'location': {
          'address': updatedLocation.address,
          'latitude': updatedLocation.latitude,
          'longitude': updatedLocation.longitude,
          'businessType': updatedLocation.businessType,
        },
        'factors': factorsData,
        'meta': metaData,
        'aiInsight': aiInsightData,
        'createdAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('❌ AI analysis failed: $e');
      rethrow;
    }
  }
  Future<AIInsightModel?> generateInsightsForReport({
    required Map<String, dynamic> scoreData,
    required String businessType,
  }) async {
    try {
      final locationData = scoreData['location'] as Map<String, dynamic>;
      final lat = locationData['lat'] as double;
      final lng = locationData['lng'] as double;
      final response = await _supabaseService.callEdgeFunction(
        'analyze-with-ai',
        {
          'lat': lat,
          'lng': lng,
          'businessType': businessType,
        },
      );
      final aiInsightData = response['aiInsight'] as Map<String, dynamic>?;
      if (aiInsightData != null) {
        return AIInsightModel.fromJson(aiInsightData);
      }
      return null;
    } catch (e) {
      print('Error generating AI insights: $e');
      return null;
    }
  }
  Future<bool> testConnection() async {
    try {
      final response = await _supabaseService.callEdgeFunction(
        'analyze-with-ai',
        {
          'lat': 43.6532,
          'lng': -79.3832,
          'businessType': 'cafe',
        },
      );
      return response.containsKey('aiInsight');
    } catch (e) {
      print('Gemini AI test failed: $e');
      return false;
    }
  }
}