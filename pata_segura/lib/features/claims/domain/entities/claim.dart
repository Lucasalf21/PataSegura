class Claim {
  final String? id;
  final int petId;
  final String clinicNif;
  final String diagnosis;
  final double amount;
  final String? pdfUrl;
  final String status;

  const Claim({
    this.id,
    required this.petId,
    required this.clinicNif,
    required this.diagnosis,
    required this.amount,
    this.pdfUrl,
    required this.status,
  });

  Claim copyWith({
    String? id,
    int? petId,
    String? clinicNif,
    String? diagnosis,
    double? amount,
    String? pdfUrl,
    String? status,
  }) {
    return Claim(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      clinicNif: clinicNif ?? this.clinicNif,
      diagnosis: diagnosis ?? this.diagnosis,
      amount: amount ?? this.amount,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      status: status ?? this.status,
    );
  }
}
