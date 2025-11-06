import 'package:flutter/foundation.dart';
import '../models/comparison_model.dart';
import '../models/report_model.dart';
import '../services/comparison_service.dart';
class ComparisonProvider with ChangeNotifier {
  final ComparisonService _comparisonService = ComparisonService.instance;
  List<LocationComparison> _comparisons = [];
  LocationComparison? _currentComparison;
  bool _isLoading = false;
  String? _error;
  List<ReportModel> _selectedLocations = [];
  List<LocationComparison> get comparisons => _comparisons;
  LocationComparison? get currentComparison => _currentComparison;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<ReportModel> get selectedLocations => _selectedLocations;
  int get selectedCount => _selectedLocations.length;
  bool get canCompare => _selectedLocations.length >= 2;
  bool get canAddMore => _selectedLocations.length < 5;
  Future<void> loadUserComparisons(String userId) async {
    try {
      _setLoading(true);
      _clearError();
      _comparisons = await _comparisonService.getUserComparisons(userId);
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError('Failed to load comparisons: ${e.toString()}');
      _setLoading(false);
    }
  }
  Future<bool> createComparison({
    required String title,
    String? description,
    String? userId,
  }) async {
    try {
      if (_selectedLocations.length < 2) {
        _setError('Please select at least 2 locations');
        return false;
      }
      _setLoading(true);
      _clearError();
      final comparison = await _comparisonService.createComparison(
        title: title,
        description: description,
        locations: _selectedLocations,
        userId: userId,
      );
      _currentComparison = comparison;
      _comparisons.insert(0, comparison);
      _selectedLocations.clear();
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to create comparison: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<void> loadComparison(String id) async {
    try {
      _setLoading(true);
      _clearError();
      final comparison = await _comparisonService.getComparison(id);
      if (comparison == null) {
        _setError('Comparison not found');
      } else {
        _currentComparison = comparison;
      }
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError('Failed to load comparison: ${e.toString()}');
      _setLoading(false);
    }
  }
  void setCurrentComparison(LocationComparison comparison) {
    _currentComparison = comparison;
    notifyListeners();
  }
  Future<bool> updateComparison(LocationComparison comparison) async {
    try {
      _setLoading(true);
      _clearError();
      final updated = await _comparisonService.updateComparison(comparison);
      _currentComparison = updated;
      final index = _comparisons.indexWhere((c) => c.id == updated.id);
      if (index != -1) {
        _comparisons[index] = updated;
      }
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to update comparison: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<bool> deleteComparison(String id) async {
    try {
      _setLoading(true);
      _clearError();
      await _comparisonService.deleteComparison(id);
      _comparisons.removeWhere((c) => c.id == id);
      if (_currentComparison?.id == id) {
        _currentComparison = null;
      }
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to delete comparison: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  void addLocation(ReportModel location) {
    if (_selectedLocations.length >= 5) {
      _setError('Maximum 5 locations can be compared');
      return;
    }
    if (_selectedLocations.any((loc) => loc.id == location.id)) {
      _setError('Location already added');
      return;
    }
    _selectedLocations.add(location);
    _clearError();
    notifyListeners();
  }
  void removeLocation(String locationId) {
    _selectedLocations.removeWhere((loc) => loc.id == locationId);
    _clearError();
    notifyListeners();
  }
  void clearSelection() {
    _selectedLocations.clear();
    _clearError();
    notifyListeners();
  }
  bool isLocationSelected(String locationId) {
    return _selectedLocations.any((loc) => loc.id == locationId);
  }
  Future<bool> addLocationToComparison(
    LocationComparison comparison,
    ReportModel location,
  ) async {
    try {
      _setLoading(true);
      _clearError();
      final updated = await _comparisonService.addLocationToComparison(
        comparison,
        location,
      );
      _currentComparison = updated;
      final index = _comparisons.indexWhere((c) => c.id == updated.id);
      if (index != -1) {
        _comparisons[index] = updated;
      }
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to add location: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<bool> removeLocationFromComparison(
    LocationComparison comparison,
    String locationId,
  ) async {
    try {
      _setLoading(true);
      _clearError();
      final updated = await _comparisonService.removeLocationFromComparison(
        comparison,
        locationId,
      );
      _currentComparison = updated;
      final index = _comparisons.indexWhere((c) => c.id == updated.id);
      if (index != -1) {
        _comparisons[index] = updated;
      }
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to remove location: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
  void _setError(String message) {
    _error = message;
    notifyListeners();
  }
  void _clearError() {
    _error = null;
  }
  void clearCurrentComparison() {
    _currentComparison = null;
    notifyListeners();
  }
  void reset() {
    _comparisons = [];
    _currentComparison = null;
    _selectedLocations = [];
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}