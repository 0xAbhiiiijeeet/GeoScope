import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../models/report_model.dart';
import 'supabase_service.dart';
class CacheService {
  static CacheService? _instance;
  CacheService._();
  static CacheService get instance {
    _instance ??= CacheService._();
    return _instance!;
  }
  final _client = SupabaseService.client;
  static const cacheTTLHours = 24;
  String _generateCacheKey(double lat, double lng, String businessType) {
    final roundedLat = (lat * 10000).round() / 10000;
    final roundedLng = (lng * 10000).round() / 10000;
    final input = '${roundedLat}_${roundedLng}_$businessType';
    final bytes = utf8.encode(input);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }
  Future<ReportModel?> getCachedAnalysis({
    required double lat,
    required double lng,
    required String businessType,
  }) async {
    try {
      final cacheKey = _generateCacheKey(lat, lng, businessType);
      print('🔍 Checking cache for key: $cacheKey');
      final response = await _client
          .from('cached_analyses')
          .select()
          .eq('cache_key', cacheKey)
          .gt('expires_at', DateTime.now().toIso8601String())
          .maybeSingle();
      if (response == null) {
        print('❌ Cache miss');
        return null;
      }
      print('✅ Cache hit!');
      await _updateCacheHit(cacheKey);
      final reportData = response['report_data'] as Map<String, dynamic>;
      final report = ReportModel.fromJson(reportData);
      return report;
    } catch (e) {
      print('⚠️ Cache lookup error: $e');
      return null; // Return null on error, will trigger fresh analysis
    }
  }
  Future<void> cacheAnalysis({
    required ReportModel report,
  }) async {
    try {
      final cacheKey = _generateCacheKey(
        report.location.latitude,
        report.location.longitude,
        report.location.businessType ?? '',
      );
      print('💾 Caching analysis with key: $cacheKey');
      final expiresAt = DateTime.now().add(
        const Duration(hours: cacheTTLHours),
      );
      final cacheEntry = {
        'cache_key': cacheKey,
        'lat': report.location.latitude,
        'lng': report.location.longitude,
        'business_type': report.location.businessType,
        'report_data': report.toJson(),
        'expires_at': expiresAt.toIso8601String(),
        'hit_count': 0,
      };
      await _client
          .from('cached_analyses')
          .upsert(cacheEntry, onConflict: 'cache_key');
      print('✅ Analysis cached successfully (expires: $expiresAt)');
    } catch (e) {
      print('⚠️ Cache save error: $e');
    }
  }
  Future<void> _updateCacheHit(String cacheKey) async {
    try {
      await _client.rpc('increment_cache_hit', params: {
        'cache_key_param': cacheKey,
      });
    } catch (e) {
      try {
        final response = await _client
            .from('cached_analyses')
            .select('hit_count')
            .eq('cache_key', cacheKey)
            .single();
        final currentHits = response['hit_count'] as int? ?? 0;
        await _client
            .from('cached_analyses')
            .update({
              'hit_count': currentHits + 1,
              'last_hit_at': DateTime.now().toIso8601String(),
            })
            .eq('cache_key', cacheKey);
      } catch (updateError) {
        print('⚠️ Failed to update cache hit count: $updateError');
      }
    }
  }
  Future<int> clearExpiredCache() async {
    try {
      print('🧹 Clearing expired cache entries...');
      final response = await _client
          .from('cached_analyses')
          .delete()
          .lt('expires_at', DateTime.now().toIso8601String())
          .select();
      final count = response.length;
      print('✅ Cleared $count expired cache entries');
      return count;
    } catch (e) {
      print('⚠️ Clear expired cache error: $e');
      return 0;
    }
  }
  Future<int> clearAllCache() async {
    try {
      print('🧹 Clearing all cache entries...');
      final response = await _client
          .from('cached_analyses')
          .delete()
          .neq('id', '00000000-0000-0000-0000-000000000000') // Delete all
          .select();
      final count = response.length;
      print('✅ Cleared $count cache entries');
      return count;
    } catch (e) {
      print('⚠️ Clear all cache error: $e');
      return 0;
    }
  }
  Future<CacheStats> getCacheStats() async {
    try {
      final response = await _client.rpc('get_cache_stats').single();
      return CacheStats.fromJson(response);
    } catch (e) {
      print('⚠️ Get cache stats error: $e');
      return CacheStats.empty();
    }
  }
  Future<void> invalidateCache({
    required double lat,
    required double lng,
    required String businessType,
  }) async {
    try {
      final cacheKey = _generateCacheKey(lat, lng, businessType);
      print('🗑️ Invalidating cache for key: $cacheKey');
      await _client
          .from('cached_analyses')
          .delete()
          .eq('cache_key', cacheKey);
      print('✅ Cache invalidated');
    } catch (e) {
      print('⚠️ Cache invalidation error: $e');
    }
  }
  Future<bool> isLocationCached({
    required double lat,
    required double lng,
    required String businessType,
  }) async {
    final cached = await getCachedAnalysis(
      lat: lat,
      lng: lng,
      businessType: businessType,
    );
    return cached != null;
  }
}
class CacheStats {
  final int totalEntries;
  final int activeEntries;
  final int expiredEntries;
  final int totalHits;
  final double avgHitsPerEntry;
  final double cacheSizeMB;
  CacheStats({
    required this.totalEntries,
    required this.activeEntries,
    required this.expiredEntries,
    required this.totalHits,
    required this.avgHitsPerEntry,
    required this.cacheSizeMB,
  });
  factory CacheStats.fromJson(Map<String, dynamic> json) {
    return CacheStats(
      totalEntries: json['total_entries'] as int? ?? 0,
      activeEntries: json['active_entries'] as int? ?? 0,
      expiredEntries: json['expired_entries'] as int? ?? 0,
      totalHits: json['total_hits'] as int? ?? 0,
      avgHitsPerEntry: (json['avg_hits_per_entry'] as num?)?.toDouble() ?? 0.0,
      cacheSizeMB: (json['cache_size_mb'] as num?)?.toDouble() ?? 0.0,
    );
  }
  factory CacheStats.empty() {
    return CacheStats(
      totalEntries: 0,
      activeEntries: 0,
      expiredEntries: 0,
      totalHits: 0,
      avgHitsPerEntry: 0.0,
      cacheSizeMB: 0.0,
    );
  }
  double get hitRate {
    if (totalEntries == 0) return 0.0;
    return (totalHits / totalEntries) * 100;
  }
  @override
  String toString() {
    return 'CacheStats(total: $totalEntries, active: $activeEntries, hits: $totalHits, size: ${cacheSizeMB.toStringAsFixed(2)}MB)';
  }
}