import 'package:uuid/uuid.dart';
import '../models/comparison_model.dart';
import '../models/report_model.dart';
import 'supabase_service.dart';
class ComparisonService {
  static ComparisonService? _instance;
  ComparisonService._();
  static ComparisonService get instance {
    _instance ??= ComparisonService._();
    return _instance!;
  }
  final _client = SupabaseService.client;
  final _uuid = const Uuid();
  Future<LocationComparison> createComparison({
    required String title,
    String? description,
    required List<ReportModel> locations,
    String? userId,
  }) async {
    try {
      if (locations.length < 2) {
        throw Exception('At least 2 locations required for comparison');
      }
      if (locations.length > 5) {
        throw Exception('Maximum 5 locations can be compared');
      }
      print('📊 Creating comparison: $title');
      final comparison = LocationComparison(
        id: _uuid.v4(),
        userId: userId,
        title: title,
        description: description,
        locations: locations,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _client.from('location_comparisons').insert({
        'id': comparison.id,
        'user_id': userId,
        'title': title,
        'description': description,
        'location_ids': locations.map((loc) => loc.id).toList(),
        'created_at': comparison.createdAt.toIso8601String(),
        'updated_at': comparison.updatedAt.toIso8601String(),
      });
      print('✅ Comparison created successfully');
      return comparison;
    } catch (e) {
      print('❌ Create comparison error: $e');
      rethrow;
    }
  }
  Future<List<LocationComparison>> getUserComparisons(String userId) async {
    try {
      print('📋 Fetching comparisons for user: $userId');
      final response = await _client
          .from('location_comparisons')
          .select('*, location_ids')
          .eq('user_id', userId)
          .order('created_at', ascending: false);
      final comparisons = <LocationComparison>[];
      for (final item in response) {
        final locationIds = item['location_ids'] as List;
        final locations = <ReportModel>[];
        for (final locationId in locationIds) {
          try {
            final reportData = await _client
                .from('analysis_history')
                .select()
                .eq('id', locationId)
                .single();
            locations.add(ReportModel.fromJson(reportData));
          } catch (e) {
            print('⚠️ Failed to load location $locationId: $e');
          }
        }
        if (locations.isNotEmpty) {
          comparisons.add(LocationComparison(
            id: item['id'] as String,
            userId: item['user_id'] as String?,
            title: item['title'] as String,
            description: item['description'] as String?,
            locations: locations,
            createdAt: DateTime.parse(item['created_at'] as String),
            updatedAt: DateTime.parse(item['updated_at'] as String),
          ));
        }
      }
      print('✅ Loaded ${comparisons.length} comparisons');
      return comparisons;
    } catch (e) {
      print('❌ Get comparisons error: $e');
      return [];
    }
  }
  Future<LocationComparison?> getComparison(String id) async {
    try {
      print('📊 Fetching comparison: $id');
      final response = await _client
          .from('location_comparisons')
          .select()
          .eq('id', id)
          .single();
      final locationIds = response['location_ids'] as List;
      final locations = <ReportModel>[];
      for (final locationId in locationIds) {
        try {
          final reportData = await _client
              .from('analysis_history')
              .select()
              .eq('id', locationId)
              .single();
          locations.add(ReportModel.fromJson(reportData));
        } catch (e) {
          print('⚠️ Failed to load location $locationId: $e');
        }
      }
      if (locations.isEmpty) {
        return null;
      }
      return LocationComparison(
        id: response['id'] as String,
        userId: response['user_id'] as String?,
        title: response['title'] as String,
        description: response['description'] as String?,
        locations: locations,
        createdAt: DateTime.parse(response['created_at'] as String),
        updatedAt: DateTime.parse(response['updated_at'] as String),
      );
    } catch (e) {
      print('❌ Get comparison error: $e');
      return null;
    }
  }
  Future<LocationComparison> updateComparison(
    LocationComparison comparison,
  ) async {
    try {
      print('📝 Updating comparison: ${comparison.id}');
      await _client
          .from('location_comparisons')
          .update({
            'title': comparison.title,
            'description': comparison.description,
            'location_ids': comparison.locations.map((loc) => loc.id).toList(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', comparison.id);
      print('✅ Comparison updated');
      return comparison.copyWith(updatedAt: DateTime.now());
    } catch (e) {
      print('❌ Update comparison error: $e');
      rethrow;
    }
  }
  Future<void> deleteComparison(String id) async {
    try {
      print('🗑️ Deleting comparison: $id');
      await _client
          .from('location_comparisons')
          .delete()
          .eq('id', id);
      print('✅ Comparison deleted');
    } catch (e) {
      print('❌ Delete comparison error: $e');
      rethrow;
    }
  }
  Future<LocationComparison> addLocationToComparison(
    LocationComparison comparison,
    ReportModel location,
  ) async {
    if (comparison.locations.length >= 5) {
      throw Exception('Maximum 5 locations allowed in comparison');
    }
    final updatedLocations = [...comparison.locations, location];
    return await updateComparison(
      comparison.copyWith(locations: updatedLocations),
    );
  }
  Future<LocationComparison> removeLocationFromComparison(
    LocationComparison comparison,
    String locationId,
  ) async {
    if (comparison.locations.length <= 2) {
      throw Exception('Minimum 2 locations required for comparison');
    }
    final updatedLocations = comparison.locations
        .where((loc) => loc.id != locationId)
        .toList();
    return await updateComparison(
      comparison.copyWith(locations: updatedLocations),
    );
  }
  Future<List<LocationComparison>> getAllComparisons({
    int limit = 20,
  }) async {
    try {
      final response = await _client
          .from('location_comparisons')
          .select()
          .order('created_at', ascending: false)
          .limit(limit);
      final comparisons = <LocationComparison>[];
      for (final item in response) {
        final locationIds = item['location_ids'] as List;
        final locations = <ReportModel>[];
        for (final locationId in locationIds) {
          try {
            final reportData = await _client
                .from('analysis_history')
                .select()
                .eq('id', locationId)
                .single();
            locations.add(ReportModel.fromJson(reportData));
          } catch (e) {
          }
        }
        if (locations.isNotEmpty) {
          comparisons.add(LocationComparison(
            id: item['id'] as String,
            userId: item['user_id'] as String?,
            title: item['title'] as String,
            description: item['description'] as String?,
            locations: locations,
            createdAt: DateTime.parse(item['created_at'] as String),
            updatedAt: DateTime.parse(item['updated_at'] as String),
          ));
        }
      }
      return comparisons;
    } catch (e) {
      print('❌ Get all comparisons error: $e');
      return [];
    }
  }
}