import 'dart:typed_data';
import 'package:pata_segura/features/claims/domain/entities/claim.dart';
import 'package:pata_segura/features/claims/domain/entities/claim_extraction.dart';

abstract class ClaimsRepository {
  Future<ClaimExtraction> processInvoiceWithAI(Uint8List imageBytes);

  Future<Claim> saveClaim(Claim claim, {Uint8List? pdfBytes});

  Future<List<Claim>> fetchClaimsHistory(int petId);

  Future<void> deleteClaim(String id);
}
