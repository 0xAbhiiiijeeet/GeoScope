import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/report_model.dart';
import '../providers/score_provider.dart';
import '../services/pdf_service.dart';
import '../utils/helpers.dart';
import '../widgets/score_meter.dart';
import '../widgets/factor_card.dart';
import '../widgets/report_chart.dart';
import '../widgets/ai_summary_card.dart';
class ReportScreen extends StatelessWidget {
  final ReportModel? report;
  const ReportScreen({super.key, this.report});
  @override
  Widget build(BuildContext context) {
    return Consumer<ScoreProvider>(
      builder: (context, scoreProvider, child) {
        final currentReport = report ?? scoreProvider.currentReport;
        if (currentReport == null) {
          return _buildEmptyState(context);
        }
        return _buildReportView(context, currentReport);
      },
    );
  }
  Widget _buildEmptyState(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.analytics_outlined, size: 80, color: AppTheme.textTertiary),
            const SizedBox(height: 24),
            Text('No Analysis Yet', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                'Select a location and analyze it to view the report',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildReportView(BuildContext context, ReportModel report) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Location Report'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'pdf_preview') await _previewPdf(context, report);
              if (value == 'pdf_share') await _sharePdf(context, report);
              if (value == 'pdf_print') await _printPdf(context, report);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'pdf_preview',
                child: Row(children: [
                  Icon(Icons.picture_as_pdf),
                  SizedBox(width: 12),
                  Text('Preview PDF'),
                ]),
              ),
              PopupMenuItem(
                value: 'pdf_share',
                child: Row(children: [
                  Icon(Icons.share),
                  SizedBox(width: 12),
                  Text('Share PDF'),
                ]),
              ),
              PopupMenuItem(
                value: 'pdf_print',
                child: Row(children: [
                  Icon(Icons.print),
                  SizedBox(width: 12),
                  Text('Print PDF'),
                ]),
              ),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(   // ✅ FIXED SPELLING
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLocationInfo(context, report),
            const SizedBox(height: 24),
            Center(
              child: ScoreMeter(
                score: report.meta.geoScore,
                size: 220,
                animate: true,
              ),
            ),
            const SizedBox(height: 32),
            _buildMetaScores(context, report),
            const SizedBox(height: 24),
            Text('Factor Breakdown',
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            FactorCard(
                title: 'Foot Traffic',
                score: report.factors.footTraffic,
                icon: Icons.directions_walk,
                delay: 0),
            const SizedBox(height: 12),
            FactorCard(
                title: 'Safety',
                score: report.factors.safety,
                icon: Icons.security,
                delay: 100),
            const SizedBox(height: 12),
            FactorCard(
                title: 'Competition',
                score: report.factors.competition,
                icon: Icons.store,
                delay: 200),
            const SizedBox(height: 12),
            FactorCard(
                title: 'Accessibility',
                score: report.factors.accessibility,
                icon: Icons.directions_transit,
                delay: 300),
            const SizedBox(height: 24),
            ReportChart(factors: report.factors),
            const SizedBox(height: 24),
            AISummaryCard(aiInsight: report.aiInsight),
            const SizedBox(height: 24),
            _buildActionButtons(context, report),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
  Widget _buildLocationInfo(BuildContext context, ReportModel report) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.location_on, color: AppTheme.primaryColor, size: 24),
            ),
            const SizedBox(width: 12),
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
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppTheme.primaryColor),
                ),
              ],
            )),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            _buildInfoChip(context, Icons.calendar_today,
                Helpers.formatRelativeTime(report.createdAt)),
            const SizedBox(width: 12),
            _buildInfoChip(
                context,
                Icons.gps_fixed,
                '${report.location.latitude.toStringAsFixed(4)}, '
                '${report.location.longitude.toStringAsFixed(4)}'),
          ])
        ],
      ),
    );
  }
  Widget _buildInfoChip(BuildContext context, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.darkSurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: AppTheme.textSecondary),
        const SizedBox(width: 6),
        Text(text, style: Theme.of(context).textTheme.bodySmall),
      ]),
    );
  }
  Widget _buildMetaScores(BuildContext context, ReportModel report) {
    return Row(children: [
      Expanded(
          child: _buildMetricCard(
              context, 'Consistency', report.meta.consistencyScore, Icons.timeline)),
      const SizedBox(width: 12),
      Expanded(
          child: _buildMetricCard(
              context, 'Data Quality', report.meta.dataQuality, Icons.verified)),
      const SizedBox(width: 12),
      Expanded(
          child: _buildMetricCard(
              context, 'Confidence', report.meta.confidenceLevel, Icons.psychology)),
    ]);
  }
  Widget _buildMetricCard(
      BuildContext context, String title, double value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: [
          Icon(icon, color: Helpers.getScoreColor(value), size: 24),
          const SizedBox(height: 8),
          Text('${value.toStringAsFixed(0)}%',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(title, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
  Widget _buildActionButtons(BuildContext context, ReportModel report) {
    return Column(children: [
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            context.read<ScoreProvider>().clearCurrentReport();
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
          icon: const Icon(Icons.add_location),
          label: const Text('Analyze Another Location'),
        ),
      ),
      const SizedBox(height: 12),

      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () async {
            await _previewPdf(context, report);   
          },
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text('Export as PDF'),
        ),
      ),
    ]);
  }
  Future<void> _previewPdf(BuildContext context, ReportModel report) async {
    try {
      Helpers.showSnackbar(context, 'Generating PDF...');
      final pdfService = PdfService.instance;
      final pdfData = await pdfService.generateReport(report);
      await pdfService.previewPdf(pdfData, 'geoscope_report_${report.id}.pdf');
      if (!context.mounted) return;
      Helpers.showSnackbar(context, 'PDF preview opened');
    } catch (e) {
      if (!context.mounted) return;
      Helpers.showSnackbar(context, 'Failed to preview PDF: $e', isError: true);
    }
  }
  Future<void> _sharePdf(BuildContext context, ReportModel report) async {
    try {
      Helpers.showSnackbar(context, 'Generating PDF...');
      final pdfData = await PdfService.instance.generateReport(report);
      await PdfService.instance
          .sharePdf(pdfData, 'geoscope_${DateTime.now().millisecondsSinceEpoch}.pdf');
    } catch (e) {
      if (!context.mounted) return;
      Helpers.showSnackbar(context, 'Failed to share PDF: $e', isError: true);
    }
  }
  Future<void> _printPdf(BuildContext context, ReportModel report) async {
    try {
      Helpers.showSnackbar(context, 'Generating PDF...');
      final pdfData = await PdfService.instance.generateReport(report);
      await PdfService.instance.printPdf(pdfData);
    } catch (e) {
      if (!context.mounted) return;
      Helpers.showSnackbar(context, 'Failed to print PDF: $e', isError: true);
    }
  }
}
