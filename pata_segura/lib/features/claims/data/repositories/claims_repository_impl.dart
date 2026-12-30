import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pata_segura/features/claims/data/models/claim_model.dart';
import 'package:pata_segura/features/claims/data/services/claims_ai_service.dart';
import 'package:pata_segura/features/claims/data/services/claims_pdf_service.dart';
import 'package:pata_segura/features/claims/domain/entities/claim.dart';
import 'package:pata_segura/features/claims/domain/entities/claim_extraction.dart';
import 'package:pata_segura/features/claims/domain/repositories/claims_repository.dart';

class ClaimsRepositoryImpl implements ClaimsRepository {
  final SupabaseClient _client;
  final ClaimsAiService _aiService;
  final ClaimsPdfService _pdfService;

  ClaimsRepositoryImpl(this._client, this._aiService, this._pdfService);

  @override
  Future<ClaimExtraction> processInvoiceWithAI(Uint8List imageBytes) async {
    return _aiService.extractInvoiceData(imageBytes);
  }

  @override
  Future<Claim> saveClaim(Claim claim, {Uint8List? pdfBytes}) async {
    final bytes = pdfBytes ?? await _pdfService.buildClaimPdf(claim);
    final userId = _client.auth.currentUser?.id ?? 'anonymous';
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final filePath = 'claims/$userId/claim_${claim.petId}_$timestamp.pdf';

    await _client.storage.from('claims_docs').uploadBinary(
      filePath,
      bytes,
      fileOptions: const FileOptions(
        contentType: 'application/pdf',
        upsert: true,
      ),
    );

    final pdfUrl =
        _client.storage.from('claims_docs').getPublicUrl(filePath);

    final model = ClaimModel.fromEntity(
      claim.copyWith(pdfUrl: pdfUrl, status: 'pending'),
    );

    final inserted = await _client
        .from('claims')
        .insert(model.toInsertJson())
        .select()
        .single();

    return ClaimModel.fromJson(inserted).toEntity();
  }

  @override
  Future<List<Claim>> fetchClaimsHistory(int petId) async {
    final response = await _client
        .from('claims')
        .select()
        .eq('pet_id', petId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => ClaimModel.fromJson(json).toEntity())
        .toList();
  }

  @override
  Future<void> deleteClaim(String id) async {
    await _client.from('claims').delete().eq('id', id);
  }
}
