import 'dart:io';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../models/report_model.dart';
import '../models/score_model.dart';
class PdfService {
  static PdfService? _instance;
  PdfService._();
  static PdfService get instance {
    _instance ??= PdfService._();
    return _instance!;
  }
  Future<Uint8List> generateReport(ReportModel report) async {
    final pdf = pw.Document();
    final fontRegular = await PdfGoogleFonts.interRegular();
    final fontBold = await PdfGoogleFonts.interBold();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          _buildHeader(report, fontBold, fontRegular),
          pw.SizedBox(height: 24),
          _buildExecutiveSummary(report, fontBold, fontRegular),
          pw.SizedBox(height: 24),
          _buildGeoScoreSection(report, fontBold, fontRegular),
          pw.SizedBox(height: 24),
          _buildFactorAnalysis(report, fontBold, fontRegular),
          pw.SizedBox(height: 24),
          if (report.aiInsight != null)
            _buildAIInsights(report, fontBold, fontRegular),
          pw.SizedBox(height: 24),
          _buildFooter(fontRegular),
        ],
      ),
    );
    return pdf.save();
  }
  pw.Widget _buildHeader(ReportModel report, pw.Font fontBold, pw.Font fontRegular) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.blue, width: 2),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'GeoScope Analysis Report',
                style: pw.TextStyle(
                  font: fontBold,
                  fontSize: 24,
                  color: PdfColors.blue,
                ),
              ),
              pw.Text(
                DateFormat('MMM dd, yyyy').format(report.createdAt),
                style: pw.TextStyle(
                  font: fontRegular,
                  fontSize: 12,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            report.location.address ?? 'Location Analysis',
            style: pw.TextStyle(
              font: fontBold,
              fontSize: 16,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Business Type: ${report.location.businessType?.replaceAll('_', ' ').toUpperCase() ?? 'N/A'}',
            style: pw.TextStyle(
              font: fontRegular,
              fontSize: 12,
              color: PdfColors.grey700,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Coordinates: ${report.location.latitude.toStringAsFixed(6)}, ${report.location.longitude.toStringAsFixed(6)}',
            style: pw.TextStyle(
              font: fontRegular,
              fontSize: 10,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ),
    );
  }
  pw.Widget _buildExecutiveSummary(ReportModel report, pw.Font fontBold, pw.Font fontRegular) {
    String getRating(double score) {
      if (score >= 80) return 'Excellent';
      if (score >= 70) return 'Very Good';
      if (score >= 60) return 'Good';
      if (score >= 50) return 'Fair';
      return 'Poor';
    }
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Executive Summary',
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 18,
            color: PdfColors.blue,
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          report.aiInsight?.summary ??
          'This location has received a GeoScore of ${report.meta.geoScore.toStringAsFixed(1)}/100, '
          'indicating ${getRating(report.meta.geoScore).toLowerCase()} potential for business development.',
          style: pw.TextStyle(
            font: fontRegular,
            fontSize: 12,
            lineSpacing: 1.5,
          ),
        ),
      ],
    );
  }
  pw.Widget _buildGeoScoreSection(ReportModel report, pw.Font fontBold, pw.Font fontRegular) {
    final score = report.meta.geoScore;
    final scoreColor = score >= 70 ? PdfColors.green :
                       score >= 50 ? PdfColors.orange : PdfColors.red;
    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'GeoScore',
            style: pw.TextStyle(
              font: fontBold,
              fontSize: 16,
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                score.toStringAsFixed(1),
                style: pw.TextStyle(
                  font: fontBold,
                  fontSize: 48,
                  color: scoreColor,
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  _buildMetricRow('Consistency', report.meta.consistencyScore, fontRegular),
                  pw.SizedBox(height: 4),
                  _buildMetricRow('Data Quality', report.meta.dataQuality, fontRegular),
                  pw.SizedBox(height: 4),
                  _buildMetricRow('Confidence', report.meta.confidenceLevel, fontRegular),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            height: 20,
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Stack(
              children: [
                pw.Container(
                  width: score * 5, // 500 max width for 100 score
                  decoration: pw.BoxDecoration(
                    color: scoreColor,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  pw.Widget _buildMetricRow(String label, double value, pw.Font font) {
    return pw.Row(
      children: [
        pw.Text(
          '$label: ',
          style: pw.TextStyle(font: font, fontSize: 10, color: PdfColors.grey700),
        ),
        pw.Text(
          '${value.toStringAsFixed(0)}%',
          style: pw.TextStyle(font: font, fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }
  pw.Widget _buildFactorAnalysis(ReportModel report, pw.Font fontBold, pw.Font fontRegular) {
    final factors = [
      {'name': 'Foot Traffic', 'value': report.factors.footTraffic, 'icon': '👣', 'weight': '30%'},
      {'name': 'Safety', 'value': report.factors.safety, 'icon': '🛡️', 'weight': '20%'},
      {'name': 'Competition', 'value': report.factors.competition, 'icon': '🏢', 'weight': '25%'},
      {'name': 'Accessibility', 'value': report.factors.accessibility, 'icon': '🚆', 'weight': '25%'},
    ];
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Factor Analysis',
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 18,
            color: PdfColors.blue,
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.grey200),
              children: [
                _buildTableCell('Factor', fontBold, isHeader: true),
                _buildTableCell('Score', fontBold, isHeader: true),
                _buildTableCell('Weight', fontBold, isHeader: true),
                _buildTableCell('Rating', fontBold, isHeader: true),
              ],
            ),
            ...factors.map((factor) {
              final score = factor['value'] as double;
              final rating = score >= 70 ? 'Excellent' :
                            score >= 60 ? 'Good' :
                            score >= 50 ? 'Fair' : 'Poor';
              return pw.TableRow(
                children: [
                  _buildTableCell('${factor['icon']} ${factor['name']}', fontRegular),
                  _buildTableCell(score.toStringAsFixed(0), fontRegular),
                  _buildTableCell(factor['weight'] as String, fontRegular),
                  _buildTableCell(rating, fontRegular),
                ],
              );
            }),
          ],
        ),
        pw.SizedBox(height: 16),
        _buildBarChart(report.factors, fontRegular),
      ],
    );
  }
  pw.Widget _buildTableCell(String text, pw.Font font, {bool isHeader = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: font,
          fontSize: isHeader ? 11 : 10,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
  pw.Widget _buildBarChart(ScoreModel factors, pw.Font font) {
    final data = [
      {'label': 'Foot Traffic', 'value': factors.footTraffic, 'color': PdfColors.blue},
      {'label': 'Safety', 'value': factors.safety, 'color': PdfColors.green},
      {'label': 'Competition', 'value': factors.competition, 'color': PdfColors.orange},
      {'label': 'Accessibility', 'value': factors.accessibility, 'color': PdfColors.purple},
    ];
    return pw.Column(
      children: data.map((item) {
        final value = item['value'] as double;
        final color = item['color'] as PdfColor;
        return pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 8),
          child: pw.Row(
            children: [
              pw.SizedBox(
                width: 100,
                child: pw.Text(
                  item['label'] as String,
                  style: pw.TextStyle(font: font, fontSize: 9),
                ),
              ),
              pw.Expanded(
                child: pw.Stack(
                  children: [
                    pw.Container(
                      height: 20,
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey200,
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                      ),
                    ),
                    pw.Container(
                      height: 20,
                      width: value * 4, // 400 max width
                      decoration: pw.BoxDecoration(
                        color: color,
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                value.toStringAsFixed(0),
                style: pw.TextStyle(font: font, fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
  pw.Widget _buildAIInsights(ReportModel report, pw.Font fontBold, pw.Font fontRegular) {
    final aiInsight = report.aiInsight!;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'AI-Powered Insights',
          style: pw.TextStyle(
            font: fontBold,
            fontSize: 18,
            color: PdfColors.blue,
          ),
        ),
        pw.SizedBox(height: 12),
        if (aiInsight.recommendations.isNotEmpty) ...[
          pw.Text(
            'Recommendations',
            style: pw.TextStyle(font: fontBold, fontSize: 14),
          ),
          pw.SizedBox(height: 8),
          ...aiInsight.recommendations.map((rec) =>
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4, left: 12),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('• ', style: pw.TextStyle(font: fontRegular, fontSize: 11)),
                  pw.Expanded(
                    child: pw.Text(
                      rec,
                      style: pw.TextStyle(font: fontRegular, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 12),
        ],
        if (aiInsight.strengths != null || aiInsight.weaknesses != null) ...[
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (aiInsight.strengths != null) ...[
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('✓ Strengths', style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.green)),
                      pw.SizedBox(height: 4),
                      ...aiInsight.strengths!.map((s) =>
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 2, left: 8),
                          child: pw.Text(s, style: pw.TextStyle(font: fontRegular, fontSize: 10)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (aiInsight.weaknesses != null) ...[
                pw.SizedBox(width: 16),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('⚠ Weaknesses', style: pw.TextStyle(font: fontBold, fontSize: 12, color: PdfColors.orange)),
                      pw.SizedBox(height: 4),
                      ...aiInsight.weaknesses!.map((w) =>
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(bottom: 2, left: 8),
                          child: pw.Text(w, style: pw.TextStyle(font: fontRegular, fontSize: 10)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          pw.SizedBox(height: 12),
        ],
        if (aiInsight.marketingTips != null && aiInsight.marketingTips!.isNotEmpty) ...[
          pw.Text(
            'Marketing Tips',
            style: pw.TextStyle(font: fontBold, fontSize: 14),
          ),
          pw.SizedBox(height: 8),
          ...aiInsight.marketingTips!.map((tip) =>
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4, left: 12),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('• ', style: pw.TextStyle(font: fontRegular, fontSize: 11)),
                  pw.Expanded(
                    child: pw.Text(
                      tip,
                      style: pw.TextStyle(font: fontRegular, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 12),
        ],
        if (aiInsight.bestFitBusinesses.isNotEmpty) ...[
          pw.Text(
            'Best Fit Businesses',
            style: pw.TextStyle(font: fontBold, fontSize: 14),
          ),
          pw.SizedBox(height: 8),
          pw.Wrap(
            spacing: 8,
            runSpacing: 4,
            children: aiInsight.bestFitBusinesses.map((business) =>
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  border: pw.Border.all(color: PdfColors.blue200),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Text(
                  business,
                  style: pw.TextStyle(font: fontRegular, fontSize: 10, color: PdfColors.blue800),
                ),
              ),
            ).toList(),
          ),
        ],
      ],
    );
  }
  pw.Widget _buildFooter(pw.Font font) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 16),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300),
        ),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            'Generated with GeoScope - Location Intelligence Platform',
            style: pw.TextStyle(
              font: font,
              fontSize: 10,
              color: PdfColors.grey600,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'https://geoscope.app',
            style: pw.TextStyle(
              font: font,
              fontSize: 10,
              color: PdfColors.blue,
            ),
          ),
        ],
      ),
    );
  }
  Future<File> savePdf(Uint8List pdfData, String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(pdfData);
    return file;
  }
  Future<void> sharePdf(Uint8List pdfData, String fileName) async {
    final file = await savePdf(pdfData, fileName);
    await Share.shareXFiles([XFile(file.path)], text: 'GeoScope Analysis Report');
  }
  Future<void> printPdf(Uint8List pdfData) async {
    await Printing.layoutPdf(
      onLayout: (format) async => pdfData,
    );
  }
  Future<void> previewPdf(Uint8List pdfData, String title) async {
    await Printing.layoutPdf(
      onLayout: (format) async => pdfData,
      name: title,
    );
  }
}