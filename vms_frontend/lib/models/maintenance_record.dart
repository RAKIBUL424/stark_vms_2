import 'enums.dart';

class MaintenanceRecord {
  final int? id;
  final int vehicleId;
  final String vehicleNumber;
  final String vehicleMake;
  final String vehicleModel;
  final DateTime maintenanceDate;
  final MaintenanceType maintenanceType;
  final double cost;
  final String workshopVendor;
  final int? odometerReading;
  final String? notes;
  final DateTime? createdAt;

  MaintenanceRecord({
    this.id,
    required this.vehicleId,
    this.vehicleNumber = '',
    this.vehicleMake = '',
    this.vehicleModel = '',
    required this.maintenanceDate,
    required this.maintenanceType,
    required this.cost,
    required this.workshopVendor,
    this.odometerReading,
    this.notes,
    this.createdAt,
  });

  factory MaintenanceRecord.fromJson(Map<String, dynamic> json) {
    return MaintenanceRecord(
      id: (json['id'] as num?)?.toInt(),
      vehicleId: (json['vehicleId'] as num?)?.toInt() ?? 0,
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      vehicleMake: json['vehicleMake']?.toString() ?? '',
      vehicleModel: json['vehicleModel']?.toString() ?? '',
      maintenanceDate: DateTime.tryParse(json['maintenanceDate']?.toString() ?? '') ?? DateTime.now(),
      maintenanceType: MaintenanceType.fromString(json['maintenanceType']?.toString()),
      cost: (json['cost'] as num?)?.toDouble() ?? 0.0,
      workshopVendor: json['workshopVendor']?.toString() ?? '',
      odometerReading: (json['odometerReading'] as num?)?.toInt(),
      notes: json['notes']?.toString(),
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    final m = maintenanceDate.month.toString().padLeft(2, '0');
    final d = maintenanceDate.day.toString().padLeft(2, '0');
    return {
      'maintenanceDate': '${maintenanceDate.year}-$m-$d',
      'maintenanceType': maintenanceType.name,
      'cost': cost,
      'workshopVendor': workshopVendor.trim(),
      if (odometerReading != null) 'odometerReading': odometerReading,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }
}
