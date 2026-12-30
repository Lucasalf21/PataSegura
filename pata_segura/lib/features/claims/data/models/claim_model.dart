import 'package:pata_segura/features/claims/domain/entities/claim.dart';

class ClaimModel {
  final String? id;
  final int petId;
  final String clinicNif;
  final String diagnosis;
  final double amount;
  final String? pdfUrl;
  final String status;

  const ClaimModel({
    this.id,
    required this.petId,
    required this.clinicNif,
    required this.diagnosis,
    required this.amount,
    this.pdfUrl,
    required this.status,
  });

  factory ClaimModel.fromJson(Map<String, dynamic> json) {
    return ClaimModel(
      id: json['id']?.toString(),
      petId: json['pet_id'] as int? ?? 0,
      clinicNif: json['clinic_nif'] ?? '',
      diagnosis: json['diagnosis'] ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      pdfUrl: json['pdf_url'],
      status: json['status'] ?? 'pending',
    );
  }

  factory ClaimModel.fromEntity(Claim claim) {
    return ClaimModel(
      id: claim.id,
      petId: claim.petId,
      clinicNif: claim.clinicNif,
      diagnosis: claim.diagnosis,
      amount: claim.amount,
      pdfUrl: claim.pdfUrl,
      status: claim.status,
    );
  }

  Claim toEntity() {
    return Claim(
      id: id,
      petId: petId,
      clinicNif: clinicNif,
      diagnosis: diagnosis,
      amount: amount,
      pdfUrl: pdfUrl,
      status: status,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'pet_id': petId,
      'clinic_nif': clinicNif,
      'diagnosis': diagnosis,
      'amount': amount,
      'pdf_url': pdfUrl,
      'status': 'pending',
    };
  }
}
