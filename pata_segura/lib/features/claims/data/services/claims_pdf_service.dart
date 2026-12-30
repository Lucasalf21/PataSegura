import 'dart:typed_data';
import 'package:pdf/widgets.dart' as pw;
import 'package:pata_segura/features/claims/domain/entities/claim.dart';

class ClaimsPdfService {
  Future<Uint8List> buildClaimPdf(Claim claim) async {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'PataSegura Claim Summary',
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 12),
              pw.Text('Claim ID: ${claim.id ?? 'pending'}'),
              pw.Text('Pet ID: ${claim.petId}'),
              pw.Text('Clinic NIF: ${claim.clinicNif}'),
              pw.Text('Diagnosis: ${claim.diagnosis}'),
              pw.Text('Amount: EUR ${claim.amount.toStringAsFixed(2)}'),
              pw.Text('Status: ${claim.status}'),
              pw.SizedBox(height: 16),
              pw.Text(
                'This document is generated automatically for claims review.',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }
}
