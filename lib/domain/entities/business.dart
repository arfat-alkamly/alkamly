class Business {
  final int? id;
  final String name;
  final String? address;
  final String? phone;
  final String? email;
  final String? gstNumber;
  final String? panNumber;
  final String? logoPath;
  final String? bankName;
  final String? accountNumber;
  final String? ifscCode;
  final String? invoiceFooter;
  final int createdAt;
  final int updatedAt;

  String? get gstin => gstNumber;

  const Business({
    this.id,
    required this.name,
    this.address,
    this.phone,
    this.email,
    this.gstNumber,
    this.panNumber,
    this.logoPath,
    this.bankName,
    this.accountNumber,
    this.ifscCode,
    this.invoiceFooter,
    required this.createdAt,
    required this.updatedAt,
  });
}
