import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/report_model.dart';
class SupabaseService {
  static SupabaseService? _instance;
  static SupabaseClient? _client;
  SupabaseService._();
  static SupabaseService get instance {
    _instance ??= SupabaseService._();
    return _instance!;
  }
  static SupabaseClient get client {
    if (_client == null) {
      throw Exception('Supabase has not been initialized. Call initialize() first.');
    }
    return _client!;
  }

  static Future<void> initialize() async {
    try {
      await dotenv.load(fileName: '.env');
      final supabaseUrl = dotenv.env['SUPABASE_URL'];
      final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'];
      if (supabaseUrl == null || supabaseAnonKey == null) {
        throw Exception(
            'Missing Supabase credentials. Please check your .env file.');
      }
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
      );
      _client = Supabase.instance.client;
      print('✅ Supabase initialized successfully');
    } catch (e) {
      print('❌ Error initializing Supabase: $e');
      rethrow;
    }
  }

  Future<String> saveAnalysisToHistory(ReportModel report) async {
    try {
      final response = await client.from('analysis_history').insert({
        'lat': report.location.latitude,
        'lng': report.location.longitude,
        'address': report.location.address,
        'business_type': report.location.businessType,
        'score_data': {
          'factors': report.factors.toJson(),
          'meta': report.meta.toJson(),
        },
        'ai_insight': report.aiInsight?.toJson(),
        'created_at': report.createdAt.toIso8601String(),
      }).select('id').single();
      return response['id'] as String;
    } catch (e) {
      print('Error saving analysis to history: $e');
      rethrow;
    }
  }

  Future<List<ReportModel>> getAnalysisHistory({
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await client
          .from('analysis_history')
          .select()
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);
      return (response as List).map((item) {
        return ReportModel.fromJson({
          'id': item['id'],
          'location': {
            'lat': item['lat'],
            'lng': item['lng'],
            'address': item['address'],
            'businessType': item['business_type'],
          },
          'factors': item['score_data']['factors'],
          'meta': item['score_data']['meta'],
          'aiInsight': item['ai_insight'],
          'createdAt': item['created_at'],
        });
      }).toList();
    } catch (e) {
      print('Error fetching analysis history: $e');
      return [];
    }
  }

  Future<void> deleteAnalysis(String id) async {
    try {
      await client.from('analysis_history').delete().eq('id', id);
    } catch (e) {
      print('Error deleting analysis: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> callEdgeFunction(
    String functionName,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await client.functions.invoke(
        functionName,
        body: body,
      );
      if (response.data == null) {
        throw Exception('Empty response from edge function');
      }
      return response.data as Map<String, dynamic>;
    } catch (e) {
      print('Error calling edge function $functionName: $e');
      rethrow;
    }
  }
}
