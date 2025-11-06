import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/comparison_provider.dart';
import '../providers/auth_provider.dart';
import '../models/comparison_model.dart';
import '../utils/helpers.dart';
import '../widgets/comparison_radar_chart.dart';
import '../widgets/location_comparison_card.dart';
class ComparisonScreen extends StatefulWidget {
  final LocationComparison? comparison;
  const ComparisonScreen({
    super.key,
    this.comparison,
  });
  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}
class _ComparisonScreenState extends State<ComparisonScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.comparison != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        context.read<ComparisonProvider>().setCurrentComparison(widget.comparison!);
      });
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Location Comparison'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveComparison,
          ),
        ],
      ),
      body: Consumer<ComparisonProvider>(
        builder: (context, comparisonProvider, child) {
          final comparison = comparisonProvider.currentComparison;
          if (comparison == null || comparison.locations.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.compare_arrows,
                    size: 64,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No locations to compare',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Add locations from the history screen',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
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
          final locations = comparison.locations;
          final bestLocation = comparison.bestLocation;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  comparison.title,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                if (comparison.description != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    comparison.description!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                  ),
                ],
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.cardDecoration(),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn(
                        'Locations',
                        locations.length.toString(),
                        Icons.location_on,
                      ),
                      _buildStatColumn(
                        'Avg Score',
                        comparison.averageGeoScore.toStringAsFixed(1),
                        Icons.analytics,
                      ),
                      _buildStatColumn(
                        'Best',
                        bestLocation?.meta.geoScore.toStringAsFixed(0) ?? 'N/A',
                        Icons.emoji_events,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: AppTheme.cardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Factor Comparison',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      ComparisonRadarChart(locations: locations),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: locations.asMap().entries.map((entry) {
                          final index = entry.key;
                          final colors = [
                            AppTheme.primaryColor,
                            AppTheme.accentColor,
                            Colors.purple,
                            Colors.orange,
                            Colors.pink,
                          ];
                          final color = colors[index % colors.length];
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Location ${index + 1}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Detailed Comparison',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                ...locations.asMap().entries.map((entry) {
                  final index = entry.key;
                  final location = entry.value;
                  final rank = comparison.getRank(location);
                  final isWinner = comparison.isWinner(location);
                  final colors = [
                    AppTheme.primaryColor,
                    AppTheme.accentColor,
                    Colors.purple,
                    Colors.orange,
                    Colors.pink,
                  ];
                  final color = colors[index % colors.length];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: LocationComparisonCard(
                      location: location,
                      rank: rank,
                      isWinner: isWinner,
                      color: color,
                      onRemove: locations.length > 2
                          ? () => _removeLocation(location.id)
                          : null,
                    ),
                  );
                }),
                const SizedBox(height: 24),
                if (bestLocation != null)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryColor.withValues(alpha: 0.2),
                          AppTheme.accentColor.withValues(alpha: 0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.primaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.emoji_events,
                              color: AppTheme.primaryColor,
                              size: 28,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Winner',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppTheme.primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          bestLocation.location.address ?? 'Unknown location',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'GeoScore: ${bestLocation.meta.geoScore.toStringAsFixed(1)}/100',
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _getWinnerReason(comparison),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
  Widget _buildStatColumn(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryColor),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
  String _getWinnerReason(LocationComparison comparison) {
    final winner = comparison.bestLocation;
    if (winner == null) return '';
    final factors = <String>[];
    if (winner.factors.footTraffic >= 80) {
      factors.add('excellent foot traffic');
    }
    if (winner.factors.safety >= 80) {
      factors.add('high safety');
    }
    if (winner.factors.competition >= 80) {
      factors.add('low competition');
    }
    if (winner.factors.accessibility >= 80) {
      factors.add('great accessibility');
    }
    if (factors.isEmpty) {
      return 'Best overall balance of all factors';
    }
    return 'Wins with ${factors.join(", ")}';
  }
  Future<void> _removeLocation(String locationId) async {
    final comparison = context.read<ComparisonProvider>().currentComparison;
    if (comparison == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Location'),
        content: const Text('Remove this location from comparison?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (!mounted) return;
      final success = await context
          .read<ComparisonProvider>()
          .removeLocationFromComparison(comparison, locationId);
      if (!mounted) return;
      if (success) {
        Helpers.showSnackbar(context, 'Location removed');
      } else {
        Helpers.showSnackbar(
          context,
          context.read<ComparisonProvider>().error ?? 'Failed to remove',
          isError: true,
        );
      }
    }
  }
  Future<void> _saveComparison() async {
    final comparisonProvider = context.read<ComparisonProvider>();
    final comparison = comparisonProvider.currentComparison;
    if (comparison == null) return;
    final titleController = TextEditingController(text: comparison.title);
    final descriptionController = TextEditingController(text: comparison.description);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save Comparison'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'Downtown vs Suburbs',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                hintText: 'Comparing best locations for cafe',
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == true) {
      if (!mounted) return;
      final authProvider = context.read<AuthProvider>();
      final userId = authProvider.userId;
      final success = await comparisonProvider.createComparison(
        title: titleController.text.trim(),
        description: descriptionController.text.trim(),
        userId: userId,
      );
      if (!mounted) return;
      if (success) {
        Helpers.showSnackbar(context, 'Comparison saved!');
      } else {
        Helpers.showSnackbar(
          context,
          comparisonProvider.error ?? 'Failed to save',
          isError: true,
        );
      }
    }
    titleController.dispose();
    descriptionController.dispose();
  }
}