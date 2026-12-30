// lib/payslip/payslip_pdf.dart
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/models.dart';

// ─────────────────────────── Couleurs (charte bordeaux) ───────────────────────────
const _bordeaux = PdfColor.fromInt(0xFF6E1423);
const _bordeauxSombre = PdfColor.fromInt(0xFF45091A);
const _bordeauxClair = PdfColor.fromInt(0xFFF7ECEE);
const _fondCarte = PdfColor.fromInt(0xFFF6F2F2);
const _ligne = PdfColor.fromInt(0xFFE6DEDF);
const _texte = PdfColor.fromInt(0xFF241A1C);
const _discret = PdfColor.fromInt(0xFF7A6F71);
const _vert = PdfColor.fromInt(0xFF1E7B4B);
const _vertClair = PdfColor.fromInt(0xFFE7F4EC);
const _rouge = PdfColor.fromInt(0xFFB3261E);
const _blanc = PdfColors.white;

// ─────────────────────────────────── Modèle ───────────────────────────────────
enum PayslipLineType { gain, retenue }

class PayslipLine {
  final String label;
  final PayslipLineType type;
  final double amount;

  const PayslipLine(this.label, this.type, this.amount);
}

class Payslip {
  final String number;
  final String employeeName;
  final String? matricule;
  final String? poste;
  final String period;
  final DateTime issueDate;
  final String paymentMode;
  final String status;
  final List<PayslipLine> lines;

  const Payslip({
    required this.number,
    required this.employeeName,
    required this.period,
    required this.issueDate,
    required this.paymentMode,
    required this.status,
    required this.lines,
    this.matricule,
    this.poste,
  });

  double get totalGains => lines
      .where((l) => l.type == PayslipLineType.gain)
      .fold(0, (s, l) => s + l.amount);

  double get totalRetenues => lines
      .where((l) => l.type == PayslipLineType.retenue)
      .fold(0, (s, l) => s + l.amount);

  double get netAPayer => totalGains - totalRetenues;

  String get qrPayload => [
        'SECDIARRA',
        'FICHE-DE-PAIE',
        number,
        employeeName,
        period,
        'NET:${netAPayer.toStringAsFixed(0)} FCFA',
      ].join('|');
}

// ───────────────────────────────── Utilitaires ─────────────────────────────────
String _fcfa(double v) {
  final isNeg = v < 0;
  final absV = v.abs();
  final asInt = absV.round();
  final digits = asInt.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(' ');
    buf.write(digits[i]);
  }
  return '${isNeg ? '-' : ''}$buf FCFA';
}

String _date(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

Future<Uint8List?> _chargerLogo() async {
  try {
    final data = await rootBundle.load('assets/images/logo_sec_diarra.png');
    return data.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}

Payslip payslipFromPayroll(PayrollModel payroll, {String? matricule, String? poste}) {
  final months = [
    '', 'Janvier', 'Février', 'Mars', 'Avril', 'Mai', 'Juin',
    'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Décembre',
  ];
  final period = '${months[payroll.mois]} ${payroll.annee}';
  final number = 'FP-${payroll.annee}${payroll.mois.toString().padLeft(2, '0')}-${payroll.id.isNotEmpty && payroll.id.length >= 6 ? payroll.id.substring(0, 6).toUpperCase() : payroll.employeeId.substring(0, 6).toUpperCase()}';
  
  final lines = <PayslipLine>[
    PayslipLine('Salaire de base', PayslipLineType.gain, payroll.salaireBase),
  ];
  if (payroll.primes > 0) {
    lines.add(PayslipLine('Primes', PayslipLineType.gain, payroll.primes));
  }
  if (payroll.bonus > 0) {
    lines.add(PayslipLine('Bonus', PayslipLineType.gain, payroll.bonus));
  }
  if (payroll.heuresSupp > 0 && payroll.tauxHeureSupp > 0) {
    lines.add(PayslipLine('Heures supplémentaires (${payroll.heuresSupp.toStringAsFixed(0)}h)', PayslipLineType.gain, payroll.heuresSupp * payroll.tauxHeureSupp));
  }
  if (payroll.cotisationsSociales > 0) {
    lines.add(PayslipLine('Cotisations sociales', PayslipLineType.retenue, payroll.cotisationsSociales));
  }
  if (payroll.impots > 0) {
    lines.add(PayslipLine('Impôts', PayslipLineType.retenue, payroll.impots));
  }
  if (payroll.retenues > 0) {
    lines.add(PayslipLine('Retenues diverses', PayslipLineType.retenue, payroll.retenues));
  }
  
  return Payslip(
    number: number,
    employeeName: payroll.employeeNom,
    period: period,
    issueDate: payroll.datePaiement ?? DateTime.now(),
    paymentMode: 'Virement bancaire',
    status: payroll.statut == 'paye' ? 'Payé' : payroll.statut == 'valide' ? 'Validé' : 'Brouillon',
    lines: lines,
    matricule: matricule,
    poste: poste,
  );
}

// ─────────────────────────────── Génération du PDF ───────────────────────────────
Future<Uint8List> buildPayslipPdf(Payslip p) async {
  final logo = await _chargerLogo();
  final doc = pw.Document(
    title: 'Fiche de paie ${p.number}',
    author: 'SEC DIARRA',
  );

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          _entete(p, logo),
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.fromLTRB(36, 28, 36, 20),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  _blocIdentite(p),
                  pw.SizedBox(height: 26),
                  _tableau(p),
                  pw.SizedBox(height: 12),
                  _sousTotaux(p),
                  pw.SizedBox(height: 26),
                  _basDePage(p),
                  pw.Spacer(),
                  _pied(p),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  return doc.save();
}

// ─────────────────────────────────── En-tête ───────────────────────────────────
pw.Widget _entete(Payslip p, Uint8List? logo) {
  final pw.Widget logoWidget = logo != null
      ? pw.Image(pw.MemoryImage(logo), fit: pw.BoxFit.contain)
      : pw.Center(
          child: pw.Text(
            'SD',
            style: pw.TextStyle(
              color: _bordeaux,
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        );

  return pw.Container(
    height: 112,
    color: _bordeaux,
    padding: const pw.EdgeInsets.symmetric(horizontal: 36),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Container(
              width: 50,
              height: 50,
              padding: const pw.EdgeInsets.all(5),
              decoration: pw.BoxDecoration(
                color: _blanc,
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: logoWidget,
            ),
            pw.SizedBox(width: 12),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'SEC DIARRA',
                  style: pw.TextStyle(
                    color: _blanc,
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  "Société d'expertise comptable",
                  style: const pw.TextStyle(color: PdfColor.fromInt(0xFFE9C9CF), fontSize: 8),
                ),
              ],
            ),
          ],
        ),
        pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(
              'FICHE DE PAIE',
              style: pw.TextStyle(
                color: _blanc,
                fontSize: 26,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Container(
              width: 168,
              height: 22,
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(
                color: _blanc,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Text(
                'N° ${p.number}',
                style: pw.TextStyle(
                  color: _bordeaux,
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

// ───────────────────────── Identité employé + carte d'infos ─────────────────────────
pw.Widget _blocIdentite(Payslip p) {
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Expanded(
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _pastille('EMPLOYÉ'),
            pw.SizedBox(height: 10),
            pw.Text(
              p.employeeName,
              style: pw.TextStyle(
                color: _texte,
                fontSize: 17,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            if (p.poste != null) ...[
              pw.SizedBox(height: 4),
              pw.Text(p.poste!, style: const pw.TextStyle(color: _discret, fontSize: 9)),
            ],
            if (p.matricule != null) ...[
              pw.SizedBox(height: 2),
              pw.Text('Matricule : ${p.matricule}',
                  style: const pw.TextStyle(color: _discret, fontSize: 9)),
            ],
          ],
        ),
      ),
      pw.Container(
        width: 232,
        padding: const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color: _fondCarte,
          borderRadius: pw.BorderRadius.circular(10),
        ),
        child: pw.Column(
          children: [
            _ligneInfo('Date d\'émission', pw.Text(_date(p.issueDate), style: _valeur())),
            _ligneInfo('N° de fiche', pw.Text(p.number, style: _valeur())),
            _ligneInfo('Période', pw.Text(p.period, style: _valeur())),
            _ligneInfo('Mode de paiement', pw.Text(p.paymentMode, style: _valeur())),
            _ligneInfo('Statut', _badgeStatut(p.status), dernier: true),
          ],
        ),
      ),
    ],
  );
}

pw.TextStyle _valeur() =>
    pw.TextStyle(color: _texte, fontSize: 8.5, fontWeight: pw.FontWeight.bold);

pw.Widget _pastille(String texte) => pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: pw.BoxDecoration(
        color: _bordeauxClair,
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Text(
        texte,
        style: pw.TextStyle(
          color: _bordeaux,
          fontSize: 7,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );

pw.Widget _ligneInfo(String label, pw.Widget valeur, {bool dernier = false}) =>
    pw.Padding(
      padding: pw.EdgeInsets.only(bottom: dernier ? 0 : 7),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(label, style: const pw.TextStyle(color: _discret, fontSize: 8)),
          valeur,
        ],
      ),
    );

pw.Widget _badgeStatut(String statut) {
  final isPaid = statut.toLowerCase().contains('payé') || statut.toLowerCase().contains('paye');
  return pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: pw.BoxDecoration(
      color: isPaid ? _vertClair : _bordeauxClair,
      border: pw.Border.all(color: isPaid ? _vert : _bordeaux, width: 0.8),
      borderRadius: pw.BorderRadius.circular(5),
    ),
    child: pw.Text(
      statut,
      style: pw.TextStyle(color: isPaid ? _vert : _bordeaux, fontSize: 8, fontWeight: pw.FontWeight.bold),
    ),
  );
}

// ─────────────────────────────────── Tableau ───────────────────────────────────
pw.Widget _tableau(Payslip p) {
  pw.Widget enteteCol(String t, int flex, pw.TextAlign align) => pw.Expanded(
        flex: flex,
        child: pw.Text(
          t,
          textAlign: align,
          style: pw.TextStyle(
            color: _blanc,
            fontSize: 7.5,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 0.6,
          ),
        ),
      );

  final entete = pw.Container(
    padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: pw.BoxDecoration(
      color: _bordeaux,
      borderRadius: pw.BorderRadius.circular(8),
    ),
    child: pw.Row(
      children: [
        enteteCol('DÉSIGNATION', 5, pw.TextAlign.left),
        enteteCol('TYPE', 2, pw.TextAlign.center),
        enteteCol('MONTANT', 3, pw.TextAlign.right),
      ],
    ),
  );

  final lignes = <pw.Widget>[];
  for (var i = 0; i < p.lines.length; i++) {
    final l = p.lines[i];
    final estGain = l.type == PayslipLineType.gain;
    final montant = estGain ? l.amount : -l.amount;
    lignes.add(
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: pw.BoxDecoration(
          color: i.isOdd ? _fondCarte : _blanc,
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Expanded(
              flex: 5,
              child: pw.Text(
                l.label,
                style: pw.TextStyle(color: _texte, fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.Expanded(
              flex: 2,
              child: pw.Text(
                estGain ? 'Gain' : 'Retenue',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  color: estGain ? _vert : _rouge,
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Expanded(
              flex: 3,
              child: pw.Text(
                _fcfa(montant),
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  color: estGain ? _bordeaux : _rouge,
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [entete, pw.SizedBox(height: 6), ...lignes],
  );
}

pw.Widget _sousTotaux(Payslip p) {
  pw.Widget ligne(String label, String valeur) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 4),
        child: pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.SizedBox(
              width: 110,
              child: pw.Text(label, style: const pw.TextStyle(color: _discret, fontSize: 8.5)),
            ),
            pw.SizedBox(
              width: 110,
              child: pw.Text(
                valeur,
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(color: _texte, fontSize: 8.5, fontWeight: pw.FontWeight.bold),
              ),
            ),
          ],
        ),
      );

  return pw.Align(
    alignment: pw.Alignment.centerRight,
    child: pw.Padding(
      padding: const pw.EdgeInsets.only(right: 14),
      child: pw.Column(
        children: [
          ligne('Total des gains', _fcfa(p.totalGains)),
          ligne('Total des retenues', _fcfa(-p.totalRetenues)),
        ],
      ),
    ),
  );
}

// ───────────────────────── Code QR + net à payer ─────────────────────────
pw.Widget _basDePage(Payslip p) {
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
    children: [
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: _blanc,
              border: pw.Border.all(color: _ligne, width: 1),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: p.qrPayload,
              width: 88,
              height: 88,
              drawText: false,
              color: _bordeauxSombre,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text('Scanner pour vérifier',
              style: const pw.TextStyle(color: _discret, fontSize: 7)),
        ],
      ),
      pw.Container(
        width: 232,
        padding: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: pw.BoxDecoration(
          borderRadius: pw.BorderRadius.circular(12),
          gradient: pw.LinearGradient(
            begin: pw.Alignment.centerLeft,
            end: pw.Alignment.centerRight,
            colors: [_bordeaux, _bordeauxSombre],
          ),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text(
              'NET À PAYER',
              style: pw.TextStyle(
                color: _blanc,
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
            pw.Text(
              _fcfa(p.netAPayer),
              style: pw.TextStyle(
                color: _blanc,
                fontSize: 15,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

pw.Widget _pied(Payslip p) => pw.Column(
      children: [
        pw.Container(height: 0.8, color: _ligne),
        pw.SizedBox(height: 8),
        pw.Text(
          "Document généré par SGE SecDiarra le ${_date(DateTime.now())}  -  SEC DIARRA, société d'expexpertise comptable",
          textAlign: pw.TextAlign.center,
          style: const pw.TextStyle(color: _discret, fontSize: 7),
        ),
      ],
    );
