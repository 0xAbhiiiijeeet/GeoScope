import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/score_provider.dart';
import '../models/report_model.dart';
import '../utils/helpers.dart';
import '../utils/constants.dart';
import 'report_screen.dart';
import 'trends_screen.dart';
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}
class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    _loadHistory();
  }
  Future<void> _loadHistory() async {
    final scoreProvider = context.read<ScoreProvider>();
    await scoreProvider.loadAnalysisHistory();
  }
  Future<void> _refreshHistory() async {
    final scoreProvider = context.read<ScoreProvider>();
    await scoreProvider.loadAnalysisHistory(refresh: true);
  }
  Future<void> _deleteAnalysis(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Analysis'),
        content: const Text(
            'Are you sure you want to delete this analysis? This action cannot be undone.'),
        backgroundColor: AppTheme.darkCard,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.errorColor,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (!mounted) return;
      await context.read<ScoreProvider>().deleteAnalysis(id);
      if (!mounted) return;
      Helpers.showSnackbar(context, 'Analysis deleted');
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analysis History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.trending_up),
            tooltip: 'View Trends',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TrendsScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshHistory,
          ),
        ],
      ),
      body: Consumer<ScoreProvider>(
        builder: (context, scoreProvider, child) {
          if (scoreProvider.isLoadingHistory) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }
          if (scoreProvider.error != null) {
            return _buildErrorState(scoreProvider.error!);
          }
          if (scoreProvider.analysisHistory.isEmpty) {
            return _buildEmptyState();
          }
          return RefreshIndicator(
            onRefresh: _refreshHistory,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: scoreProvider.analysisHistory.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final report = scoreProvider.analysisHistory[index];
                return _buildHistoryItem(report);
              },
            ),
          );
        },
      ),
    );
  }
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 80,
            color: AppTheme.textTertiary,
          ),
          const SizedBox(height: 24),
          Text(
            'No Analysis History',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              'Your analyzed locations will appear here',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: AppTheme.errorColor,
          ),
          const SizedBox(height: 24),
          Text(
            'Error Loading History',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              error,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _refreshHistory,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
  Widget _buildHistoryItem(ReportModel report) {
    final scoreColor = Helpers.getScoreColor(report.meta.geoScore);
    final scoreLabel = AppConstants.getScoreLabel(report.meta.geoScore);
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ReportScreen(report: report),
          ),
        );
      },
      child: Container(
        decoration: AppTheme.cardDecoration(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: scoreColor,
                      width: 3,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      report.meta.geoScore.toStringAsFixed(0),
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: scoreColor,
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.location.address ?? 'Unknown Location',
                        style: Theme.of(context).textTheme.titleLarge,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report.location.businessType
                                ?.replaceAll('_', ' ')
                                .toUpperCase() ??
                            'Business',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.primaryColor,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  color: AppTheme.errorColor,
                  onPressed: () => _deleteAnalysis(report.id),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: scoreColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: scoreColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    scoreLabel,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scoreColor,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                const Spacer(),
                Text(
                  Helpers.formatRelativeTime(report.createdAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildFactorSummary(
                  context,
                  Icons.directions_walk,
                  report.factors.footTraffic,
                ),
                _buildFactorSummary(
                  context,
                  Icons.security,
                  report.factors.safety,
                ),
                _buildFactorSummary(
                  context,
                  Icons.store,
                  report.factors.competition,
                ),
                _buildFactorSummary(
                  context,
                  Icons.directions_transit,
                  report.factors.accessibility,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildFactorSummary(
      BuildContext context, IconData icon, double score) {
    final scoreColor = Helpers.getScoreColor(score);
    return Column(
      children: [
        Icon(
          icon,
          color: scoreColor,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          score.toStringAsFixed(0),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scoreColor,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}