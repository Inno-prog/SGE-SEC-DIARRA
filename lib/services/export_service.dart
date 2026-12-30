import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/employee_model.dart';
import '../models/schedule_model.dart';
import '../core/widgets/common_widgets.dart';

class ExportService {
  static Future<Uint8List> _generatePdf({
    required String title,
    required List<pw.Widget> content,
    String? subtitle,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        header: (context) => pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.only(bottom: 16),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(width: 1, color: PdfColors.grey300)),
          ),
          child: pw.Column(
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blueGrey900,
                ),
              ),
              if (subtitle != null) ...[
                pw.SizedBox(height: 4),
                pw.Text(
                  subtitle,
                  style: pw.TextStyle(fontSize: 12, color: PdfColors.grey600),
                ),
              ],
              pw.SizedBox(height: 8),
              pw.Text(
                'Généré le ${_formatDate(DateTime.now())}',
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey500),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 16),
          child: pw.Text(
            'Page ${context.pageNumber} / ${context.pagesCount}',
            style: pw.TextStyle(fontSize: 10, color: PdfColors.grey500),
          ),
        ),
        build: (context) => content,
      ),
    );

    return pdf.save();
  }

  static String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  // ========== EMPLOYEES ==========

  static Future<Uint8List> generateEmployeesPdf({
    required List<EmployeeModel> employees,
    String? searchQuery,
    DateTimeRange? dateRange,
  }) async {
    final content = <pw.Widget>[
      // Summary stats
      pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: PdfColors.blue50,
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
          children: [
            _buildStatCard('Total', employees.length.toString(), PdfColors.blue),
            _buildStatCard('Actifs', employees.where((e) => e.statut.toLowerCase() == 'actif').length.toString(), PdfColors.green),
            _buildStatCard('En congé', employees.where((e) => e.statut.toLowerCase() == 'conge').length.toString(), PdfColors.orange),
            _buildStatCard('Suspendus', employees.where((e) => e.statut.toLowerCase() == 'suspendu').length.toString(), PdfColors.red),
          ],
        ),
      ),
      pw.SizedBox(height: 16),

      // Data table
      pw.Table(
        columnWidths: {
          0: const pw.FlexColumnWidth(3),
          1: const pw.FlexColumnWidth(2),
          2: const pw.FlexColumnWidth(3),
          3: const pw.FlexColumnWidth(2),
          4: const pw.FlexColumnWidth(2),
          5: const pw.FlexColumnWidth(2),
          6: const pw.FlexColumnWidth(2),
        },
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        children: [
          // Header
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
            children: [
              _headerCell('Employé'),
              _headerCell('Matricule'),
              _headerCell('Email'),
              _headerCell('Téléphone'),
              _headerCell('Département'),
              _headerCell('Contrat'),
              _headerCell('Statut'),
            ],
          ),
          // Data rows
          ...employees.map((e) => pw.TableRow(
            children: [
              _dataCell(e.fullName),
              _dataCell(e.matricule),
              _dataCell(e.email),
              _dataCell(e.telephone.isEmpty ? '—' : e.telephone),
              _dataCell(e.departementNom),
              _dataCell(e.typeContrat),
              _dataCell(e.statut, color: _statusColor(e.statut)),
            ],
          )),
        ],
      ),
    ];

    return _generatePdf(
      title: 'Liste des employés',
      subtitle: 'SGE SecDiarra - ${employees.length} employé(s)',
      content: content,
    );
  }

  static pw.Widget _buildStatCard(String label, String value, PdfColor color) {
    return pw.Column(
      children: [
        pw.Text(value, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: color)),
        pw.SizedBox(height: 2),
        pw.Text(label, style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
      ],
    );
  }

  static pw.Widget _headerCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
    );
  }

  static pw.Widget _dataCell(String text, {PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text, style: pw.TextStyle(fontSize: 9, color: color ?? PdfColors.black)),
    );
  }

  static PdfColor _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'actif': return PdfColors.green;
      case 'suspendu': return PdfColors.red;
      case 'demissionnaire': return PdfColors.grey;
      case 'conge': return PdfColors.orange;
      default: return PdfColors.grey;
    }
  }

  // ========== SCHEDULES ==========

  static Future<Uint8List> generateSchedulesPdf({
    required List<ScheduleModel> schedules,
  }) async {
    final content = <pw.Widget>[
      // Summary
      pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: PdfColors.blue50,
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
          children: [
            _buildStatCard('Total', schedules.length.toString(), PdfColors.blue),
            _buildStatCard('Normaux', schedules.where((s) => s.type == 'normal').length.toString(), PdfColors.green),
            _buildStatCard('Nuit', schedules.where((s) => s.type == 'nuit').length.toString(), PdfColors.purple),
            _buildStatCard('Weekend', schedules.where((s) => s.type == 'weekend').length.toString(), PdfColors.orange),
            _buildStatCard('Rotation', schedules.where((s) => s.type == 'rotation').length.toString(), PdfColors.teal),
          ],
        ),
      ),
      pw.SizedBox(height: 16),

      // Data table
      pw.Table(
        columnWidths: {
          0: const pw.FlexColumnWidth(3),
          1: const pw.FlexColumnWidth(2),
          2: const pw.FlexColumnWidth(2),
          3: const pw.FlexColumnWidth(2),
          4: const pw.FlexColumnWidth(2),
        },
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: PdfColors.blueGrey800),
            children: [
              _headerCell('Nom'),
              _headerCell('Type'),
              _headerCell('Heures'),
              _headerCell('Jours'),
              _headerCell('Créé le'),
            ],
          ),
          ...schedules.map((s) => pw.TableRow(
            children: [
              _dataCell(s.nom),
              _dataCell(s.type, color: _typeColor(s.type)),
              _dataCell('${s.debut} → ${s.fin}'),
              _dataCell(s.jours),
              _dataCell('${s.createdAt.day.toString().padLeft(2, '0')}/${s.createdAt.month.toString().padLeft(2, '0')}/${s.createdAt.year}'),
            ],
          )),
        ],
      ),
    ];

    return _generatePdf(
      title: 'Liste des horaires',
      subtitle: 'SGE SecDiarra - ${schedules.length} horaire(s)',
      content: content,
    );
  }

  static PdfColor _typeColor(String type) {
    switch (type) {
      case 'nuit': return PdfColors.purple;
      case 'weekend': return PdfColors.orange;
      case 'rotation': return PdfColors.teal;
      default: return PdfColors.blue;
    }
  }

  // ========== EXPORT ACTIONS ==========

  static Future<void> exportAndDownload({
    required String fileName,
    required Future<Uint8List> Function() generatePdf,
    BuildContext? context,
  }) async {
    try {
      final bytes = await generatePdf();

      // Download on web / Save on mobile
      await Printing.layoutPdf(onLayout: (format) async => bytes);

      if (context != null && context.mounted) {
        showSnack(context, 'PDF généré : $fileName');
      }
    } catch (e) {
      if (context != null && context.mounted) {
        showSnack(context, 'Erreur export: $e', isError: true);
      }
    }
  }

  static Future<void> sharePdf({
    required String fileName,
    required Future<Uint8List> Function() generatePdf,
    String? subject,
    String? text,
    BuildContext? context,
  }) async {
    try {
      final bytes = await generatePdf();

      // Save to temp file and share
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(bytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: subject,
          text: text,
        ),
      );

      if (context != null && context.mounted) {
        showSnack(context, 'Partage initié');
      }
    } catch (e) {
      if (context != null && context.mounted) {
        showSnack(context, 'Erreur partage: $e', isError: true);
      }
    }
  }

  static Future<void> printPdf({
    required Future<Uint8List> Function() generatePdf,
    String? jobName,
    BuildContext? context,
  }) async {
    try {
      await Printing.layoutPdf(
        onLayout: (format) async => await generatePdf(),
        name: jobName ?? 'Document',
      );

      if (context != null && context.mounted) {
        showSnack(context, 'Impression lancée');
      }
    } catch (e) {
      if (context != null && context.mounted) {
        showSnack(context, 'Erreur impression: $e', isError: true);
      }
    }
  }
}