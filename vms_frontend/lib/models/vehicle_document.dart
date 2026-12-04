import 'enums.dart';

class VehicleDocument {
  final int id;
  final int vehicleId;
  final String vehicleNumber;
  final String vehicleMake;
  final String vehicleModel;
  final DocumentType documentType;
  final String? documentNumber;
  final String? title;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final String? fileName;
  final String? contentType;
  final int? fileSize;
  final bool hasFile;
  final String? notes;
  final DateTime? uploadedAt;
  final ExpiryStatus expiryStatus;
  final int? daysUntilExpiry;

  VehicleDocument({
    required this.id,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.vehicleMake,
    required this.vehicleModel,
    required this.documentType,
    this.documentNumber,
    this.title,
    this.issueDate,
    this.expiryDate,
    this.fileName,
    this.contentType,
    this.fileSize,
    required this.hasFile,
    this.notes,
    this.uploadedAt,
    required this.expiryStatus,
    this.daysUntilExpiry,
  });

  factory VehicleDocument.fromJson(Map<String, dynamic> json) {
    return VehicleDocument(
      id: (json['id'] as num).toInt(),
      vehicleId: (json['vehicleId'] as num).toInt(),
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      vehicleMake: json['vehicleMake']?.toString() ?? '',
      vehicleModel: json['vehicleModel']?.toString() ?? '',
      documentType: DocumentType.fromString(json['documentType']?.toString()),
      documentNumber: json['documentNumber']?.toString(),
      title: json['title']?.toString(),
      issueDate: json['issueDate'] != null ? DateTime.tryParse(json['issueDate'].toString()) : null,
      expiryDate: json['expiryDate'] != null ? DateTime.tryParse(json['expiryDate'].toString()) : null,
      fileName: json['fileName']?.toString(),
      contentType: json['contentType']?.toString(),
      fileSize: (json['fileSize'] as num?)?.toInt(),
      hasFile: json['hasFile'] as bool? ?? false,
      notes: json['notes']?.toString(),
      uploadedAt: json['uploadedAt'] != null ? DateTime.tryParse(json['uploadedAt'].toString()) : null,
      expiryStatus: ExpiryStatus.fromString(json['expiryStatus']?.toString()),
      daysUntilExpiry: (json['daysUntilExpiry'] as num?)?.toInt(),
    );
  }

  String get displayTitle => (title != null && title!.isNotEmpty) ? title! : documentType.label;
}
