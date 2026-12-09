import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../animal_management/repositories/animal_repository.dart';

import 'dart:typed_data';

import '../models/medical_record.dart';

class ConsultationPdfService {
  static final AnimalRepository _animalRepository = AnimalRepository();
  static Future<Uint8List> generatePdf(MedicalRecord record) async {
    final pdf = pw.Document();
    final animal = await _animalRepository.getAnimalById(record.animalId);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 15),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.teal, width: 2),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'VetSuivi',
                      style: pw.TextStyle(
                        fontSize: 28,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.teal,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'Veterinary Care & Medical Records',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey,
                      ),
                    ),
                  ],
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.teal,
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Text(
                    'CONSULTATION REPORT',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 25),

          pw.SizedBox(height: 20),

          pw.Divider(),

          pw.SizedBox(height: 15),

          pw.Text(
            'Consultation Date: ${record.consultationDate.toString().split(" ")[0]}',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),

          pw.SizedBox(height: 20),
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(15),
            decoration: pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: PdfColors.grey300),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Animal Information',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.teal,
                  ),
                ),
                pw.SizedBox(height: 12),

                pw.Text('Name: ${animal?.name ?? "Not provided"}'),
                pw.SizedBox(height: 5),

                pw.Text('ID: ${animal?.id ?? "Not found"}'),
                pw.SizedBox(height: 5),

                pw.Text(
                  'Identification Number: ${animal?.identificationNumber ?? "Not provided"}',
                ),
                pw.SizedBox(height: 5),

                pw.Text('Species: ${animal?.species.name ?? "Not found"}'),
                pw.SizedBox(height: 5),

                pw.Text('Breed: ${animal?.breed ?? "Not provided"}'),
                pw.SizedBox(height: 5),

                pw.Text('Sex: ${animal?.sex.name ?? "Not found"}'),
                pw.SizedBox(height: 5),

                pw.Text(
                  'Birth Date: ${animal?.birthDate?.toString().split(" ")[0] ?? "Not provided"}',
                ),
                pw.SizedBox(height: 5),

                pw.Text(
                  'Weight: ${animal?.weight != null ? "${animal!.weight} kg" : "Not provided"}',
                ),
                pw.SizedBox(height: 5),

                pw.Text('Color: ${animal?.color ?? "Not provided"}'),
              ],
            ),
          ),

          pw.SizedBox(height: 20),

          _section('Symptoms', record.symptoms),

          _section('Diagnosis', record.diagnosis),

          _section('Treatment', record.treatment),

          _section('Additional Notes', record.notes),

          pw.SizedBox(height: 30),

          pw.Divider(),

          pw.SizedBox(height: 10),

          pw.Center(
            child: pw.Text(
              'Generated by VetSuivi',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey),
            ),
          ),
        ],
      ),
    );
    return pdf.save();
  }

  static Future<void> previewPdf(MedicalRecord record) async {
    final bytes = await generatePdf(record);

    await Printing.layoutPdf(
      onLayout: (format) async => bytes,
      name: 'VetSuivi_Consultation_Report.pdf',
    );
  }

  static pw.Widget _section(String title, String content) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 16,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.teal,
          ),
        ),

        pw.SizedBox(height: 8),

        pw.Text(
          content.isEmpty ? 'Not provided' : content,
          style: const pw.TextStyle(fontSize: 12),
        ),

        pw.SizedBox(height: 20),
      ],
    );
  }
}
