import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../core/theme.dart';
import '../models/report_model.dart';
class ComparisonRadarChart extends StatelessWidget {
  final List<ReportModel> locations;
  final List<Color> colors;
  const ComparisonRadarChart({
    super.key,
    required this.locations,
    this.colors = const [
      AppTheme.primaryColor,
      AppTheme.accentColor,
      Colors.purple,
      Colors.orange,
      Colors.pink,
    ],
  });
  @override
  Widget build(BuildContext context) {
    if (locations.isEmpty) {
      return const Center(child: Text('No locations to compare'));
    }
    return AspectRatio(
      aspectRatio: 1.3,
      child: RadarChart(
        RadarChartData(
          radarShape: RadarShape.polygon,
          radarBorderData: const BorderSide(
            color: AppTheme.darkBorder,
            width: 2,
          ),
          gridBorderData: const BorderSide(
            color: AppTheme.darkBorder,
            width: 1,
          ),
          tickBorderData: const BorderSide(
            color: Colors.transparent,
          ),
          tickCount: 5,
          ticksTextStyle: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 10,
          ),
          radarBackgroundColor: Colors.transparent,
          dataSets: _buildDataSets(),
          titleTextStyle: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          getTitle: (index, angle) {
            switch (index) {
              case 0:
                return const RadarChartTitle(text: 'Foot Traffic');
              case 1:
                return const RadarChartTitle(text: 'Safety');
              case 2:
                return const RadarChartTitle(text: 'Competition');
              case 3:
                return const RadarChartTitle(text: 'Accessibility');
              default:
                return const RadarChartTitle(text: '');
            }
          },
        ),
      ),
    );
  }
  List<RadarDataSet> _buildDataSets() {
    final dataSets = <RadarDataSet>[];
    for (int i = 0; i < locations.length; i++) {
      final location = locations[i];
      final color = colors[i % colors.length];
      dataSets.add(
        RadarDataSet(
          fillColor: color.withValues(alpha: 0.2),
          borderColor: color,
          borderWidth: 2,
          entryRadius: 3,
          dataEntries: [
            RadarEntry(value: location.factors.footTraffic),
            RadarEntry(value: location.factors.safety),
            RadarEntry(value: location.factors.competition),
            RadarEntry(value: location.factors.accessibility),
          ],
        ),
      );
    }
    return dataSets;
  }
}