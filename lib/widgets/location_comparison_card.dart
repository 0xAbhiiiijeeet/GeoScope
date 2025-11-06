import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme.dart';
import '../models/report_model.dart';
class LocationComparisonCard extends StatelessWidget {
  final ReportModel location;
  final int rank;
  final bool isWinner;
  final Color color;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  const LocationComparisonCard({
    super.key,
    required this.location,
    required this.rank,
    this.isWinner = false,
    this.color = AppTheme.primaryColor,
    this.onTap,
    this.onRemove,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.cardDecoration().copyWith(
        border: isWinner
            ? Border.all(color: color, width: 2)
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isWinner
                            ? color.withValues(alpha: 0.2)
                            : AppTheme.darkBorder.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isWinner ? color : AppTheme.darkBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isWinner)
                            Icon(
                              Icons.emoji_events,
                              size: 16,
                              color: color,
                            ),
                          if (isWinner) const SizedBox(width: 4),
                          Text(
                            '#$rank',
                            style: TextStyle(
                              color: isWinner ? color : AppTheme.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (onRemove != null)
                      IconButton(
                        onPressed: onRemove,
                        icon: const Icon(Icons.close, size: 20),
                        color: AppTheme.textSecondary,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  location.location.address ?? 'Unknown location',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  location.location.businessType?.replaceAll('_', ' ').toUpperCase() ?? 'N/A',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'GeoScore',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                    ),
                    const Spacer(),
                    Text(
                      location.meta.geoScore.toStringAsFixed(1),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: location.meta.geoScore / 100,
                    backgroundColor: AppTheme.darkBorder,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 16),
                _buildFactorRow(
                  'Foot Traffic',
                  location.factors.footTraffic,
                  Icons.directions_walk,
                ),
                const SizedBox(height: 8),
                _buildFactorRow(
                  'Safety',
                  location.factors.safety,
                  Icons.shield,
                ),
                const SizedBox(height: 8),
                _buildFactorRow(
                  'Competition',
                  location.factors.competition,
                  Icons.business,
                ),
                const SizedBox(height: 8),
                _buildFactorRow(
                  'Accessibility',
                  location.factors.accessibility,
                  Icons.train,
                ),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideX(begin: 0.2, end: 0);
  }
  Widget _buildFactorRow(String label, double value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
        Text(
          value.toStringAsFixed(0),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}