import 'package:flutter/foundation.dart';
import '../models/location_model.dart';
import '../models/report_model.dart';
import '../services/score_service.dart';
import '../services/supabase_service.dart';
class ScoreProvider with ChangeNotifier {
  final ScoreService _scoreService = ScoreService.instance;
  final SupabaseService _supabaseService = SupabaseService.instance;
  ReportModel? _currentReport;
  List<ReportModel> _analysisHistory = [];
  bool _isAnalyzing = false;
  bool _isLoadingHistory = false;
  String? _error;
  ReportModel? get currentReport => _currentReport;
  List<ReportModel> get analysisHistory => _analysisHistory;
  bool get isAnalyzing => _isAnalyzing;
  bool get isLoadingHistory => _isLoadingHistory;
  String? get error => _error;
  bool get hasReport => _currentReport != null;
  Future<void> analyzeLocationWithAI(LocationModel location) async {
    try {
      _setAnalyzing(true);
      _clearError();
      if (!_scoreService.isValidLocation(location)) {
        throw Exception('Invalid location coordinates');
      }
      _currentReport = await _scoreService.generateAnalysisWithAI(location);
      try {
        await _saveToHistory(_currentReport!);
      } catch (e) {
        print('Warning: Failed to save to history: $e');
      }
      _setAnalyzing(false);
      notifyListeners();
    } catch (e) {
      _setError('Failed to analyze location: ${e.toString()}');
      _setAnalyzing(false);
    }
  }
  Future<void> analyzeLocation(LocationModel location) async {
    try {
      _setAnalyzing(true);
      _clearError();
      if (!_scoreService.isValidLocation(location)) {
        throw Exception('Invalid location coordinates');
      }
      _currentReport = await _scoreService.generateAnalysis(location);
      try {
        await _saveToHistory(_currentReport!);
      } catch (e) {
        print('Warning: Failed to save to history: $e');
      }
      _setAnalyzing(false);
      notifyListeners();
    } catch (e) {
      _setError('Failed to analyze location: ${e.toString()}');
      _setAnalyzing(false);
    }
  }
  Future<void> _saveToHistory(ReportModel report) async {
    try {
      final id = await _supabaseService.saveAnalysisToHistory(report);
      _currentReport = report.copyWith(id: id);
      _analysisHistory.insert(0, _currentReport!);
      notifyListeners();
    } catch (e) {
      print('Error saving to history: $e');
    }
  }
  Future<void> loadAnalysisHistory({bool refresh = false}) async {
    if (_analysisHistory.isNotEmpty && !refresh) {
      return;
    }
    try {
      _setLoadingHistory(true);
      _clearError();
      _analysisHistory = await _supabaseService.getAnalysisHistory(
        limit: 50,
        offset: 0,
      );
      _setLoadingHistory(false);
      notifyListeners();
    } catch (e) {
      _setError('Failed to load history: ${e.toString()}');
      _setLoadingHistory(false);
    }
  }
  Future<void> deleteAnalysis(String id) async {
    try {
      await _supabaseService.deleteAnalysis(id);
      _analysisHistory.removeWhere((report) => report.id == id);
      notifyListeners();
    } catch (e) {
      _setError('Failed to delete analysis: ${e.toString()}');
    }
  }
  void setCurrentReport(ReportModel report) {
    _currentReport = report;
    notifyListeners();
  }
  void clearCurrentReport() {
    _currentReport = null;
    _clearError();
    notifyListeners();
  }
  Future<void> reAnalyzeLocation(LocationModel location) async {
    await analyzeLocation(location);
  }
  void _setAnalyzing(bool value) {
    _isAnalyzing = value;
    notifyListeners();
  }
  void _setLoadingHistory(bool value) {
    _isLoadingHistory = value;
    notifyListeners();
  }
  void _setError(String message) {
    _error = message;
    notifyListeners();
  }
  void _clearError() {
    _error = null;
  }
  void reset() {
    _currentReport = null;
    _isAnalyzing = false;
    _error = null;
    notifyListeners();
  }
  void clearAll() {
    _currentReport = null;
    _analysisHistory = [];
    _isAnalyzing = false;
    _isLoadingHistory = false;
    _error = null;
    notifyListeners();
  }
}