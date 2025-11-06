import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/report_model.dart';
import '../providers/auth_provider.dart';
import '../services/trend_service.dart';
import '../utils/helpers.dart';
import '../widgets/trend_chart.dart';
class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key});
  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}
class _TrendsScreenState extends State<TrendsScreen> {
  final _trendService = TrendService.instance;
  List<ReportModel>? _history;
  TrendStats? _stats;
  bool _isLoading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _loadHistory();
  }
  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.userId;
      if (userId == null) {
        setState(() {
          _error = 'Please sign in to view trends';
          _isLoading = false;
        });
        return;
      }
      final history = await _trendService.getUserHistory(
        userId: userId,
        limit: 50,
      );
      if (history.isEmpty) {
        setState(() {
          _history = [];
          _isLoading = false;
        });
        return;
      }
      final stats = _trendService.calculateTrendStats(history);
      setState(() {
        _history = history;
        _stats = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historical Trends'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadHistory,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppTheme.primaryColor,
        ),
      );
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 64,
              color: AppTheme.errorColor,
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading trends',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _error!,
                style: const TextStyle(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadHistory,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (_history == null || _history!.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.trending_up,
              size: 64,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 16),
            const Text(
              'No Historical Data',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                'Analyze locations to start tracking trends over time',
                style: TextStyle(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Go Back'),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadHistory,
      color: AppTheme.primaryColor,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSummaryCard(),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration(),
              child: TrendChart(
                history: _history!,
                title: 'GeoScore Over Time',
                height: 280,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Factor Trends',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            FactorTrendChart(
              history: _history!,
              factorName: 'Foot Traffic',
              getFactorValue: (r) => r.factors.footTraffic,
              height: 120,
            ),
            const SizedBox(height: 12),
            FactorTrendChart(
              history: _history!,
              factorName: 'Safety',
              getFactorValue: (r) => r.factors.safety,
              height: 120,
            ),
            const SizedBox(height: 12),
            FactorTrendChart(
              history: _history!,
              factorName: 'Competition',
              getFactorValue: (r) => r.factors.competition,
              height: 120,
            ),
            const SizedBox(height: 12),
            FactorTrendChart(
              history: _history!,
              factorName: 'Accessibility',
              getFactorValue: (r) => r.factors.accessibility,
              height: 120,
            ),
            const SizedBox(height: 24),
            _buildRecentAnalyses(),
          ],
        ),
      ),
    );
  }
  Widget _buildSummaryCard() {
    if (_stats == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.1),
            AppTheme.accentColor.withValues(alpha: 0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getTrendIcon(_stats!.trendDirection),
                color: _getTrendColor(_stats!.trendDirection),
                size: 28,
              ),
              const SizedBox(width: 12),
              Text(
                'Overall Trend',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Average Score',
                  _stats!.averageScore.toStringAsFixed(1),
                  Icons.analytics,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  'Data Points',
                  _stats!.dataPoints.toString(),
                  Icons.data_usage,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Min Score',
                  _stats!.minScore.toStringAsFixed(1),
                  Icons.arrow_downward,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  'Max Score',
                  _stats!.maxScore.toStringAsFixed(1),
                  Icons.arrow_upward,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _getTrendColor(_stats!.trendDirection).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  _getTrendIcon(_stats!.trendDirection),
                  color: _getTrendColor(_stats!.trendDirection),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  _stats!.trendDescription,
                  style: TextStyle(
                    color: _getTrendColor(_stats!.trendDirection),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: AppTheme.textSecondary),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
  Widget _buildRecentAnalyses() {
    if (_history == null || _history!.isEmpty) {
      return const SizedBox.shrink();
    }
    final recent = List<ReportModel>.from(_history!)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final topRecent = recent.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Analyses',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        ...topRecent.map((report) => _buildRecentAnalysisCard(report)),
      ],
    );
  }
  Widget _buildRecentAnalysisCard(ReportModel report) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Helpers.getScoreColor(report.meta.geoScore)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              report.meta.geoScore.toStringAsFixed(0),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Helpers.getScoreColor(report.meta.geoScore),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.location.address ?? 'Unknown Location',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  Helpers.formatRelativeTime(report.createdAt),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right,
            color: AppTheme.textSecondary,
          ),
        ],
      ),
    );
  }
  IconData _getTrendIcon(TrendDirection direction) {
    switch (direction) {
      case TrendDirection.improving:
        return Icons.trending_up;
      case TrendDirection.declining:
        return Icons.trending_down;
      case TrendDirection.stable:
        return Icons.trending_flat;
    }
  }
  Color _getTrendColor(TrendDirection direction) {
    switch (direction) {
      case TrendDirection.improving:
        return AppTheme.successColor;
      case TrendDirection.declining:
        return AppTheme.errorColor;
      case TrendDirection.stable:
        return AppTheme.warningColor;
    }
  }
}