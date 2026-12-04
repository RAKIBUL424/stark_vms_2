import 'driver.dart';
import 'enums.dart';

class Vehicle {
  final int? id;
  final String vehicleNumber;
  final String make;
  final String model;
  final int vehicleYear;
  final VehicleStatus status;
  final DriverSummary? driver;
  final int? driverId;
  final int documentCount;
  final int expiredDocumentCount;
  final int expiringSoonDocumentCount;
  final int maintenanceCount;
  final double totalMaintenanceCost;
  final DateTime? lastMaintenanceDate;

  Vehicle({
    this.id,
    required this.vehicleNumber,
    required this.make,
    required this.model,
    required this.vehicleYear,
    this.status = VehicleStatus.ACTIVE,
    this.driver,
    this.driverId,
    this.documentCount = 0,
    this.expiredDocumentCount = 0,
    this.expiringSoonDocumentCount = 0,
    this.maintenanceCount = 0,
    this.totalMaintenanceCost = 0.0,
    this.lastMaintenanceDate,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    final driverMap = json['driver'] as Map<String, dynamic>?;
    final parsedDriver = driverMap != null ? DriverSummary.fromJson(driverMap) : null;
    return Vehicle(
      id: (json['id'] as num?)?.toInt(),
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      make: json['make']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      vehicleYear: (json['vehicleYear'] as num?)?.toInt() ?? DateTime.now().year,
      status: VehicleStatus.fromString(json['status']?.toString()),
      driver: parsedDriver,
      driverId: parsedDriver?.id,
      documentCount: (json['documentCount'] as num?)?.toInt() ?? 0,
      expiredDocumentCount: (json['expiredDocumentCount'] as num?)?.toInt() ?? 0,
      expiringSoonDocumentCount: (json['expiringSoonDocumentCount'] as num?)?.toInt() ?? 0,
      maintenanceCount: (json['maintenanceCount'] as num?)?.toInt() ?? 0,
      totalMaintenanceCost: (json['totalMaintenanceCost'] as num?)?.toDouble() ?? 0.0,
      lastMaintenanceDate: json['lastMaintenanceDate'] != null
          ? DateTime.tryParse(json['lastMaintenanceDate'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'vehicleNumber': vehicleNumber.trim(),
      'make': make.trim(),
      'model': model.trim(),
      'vehicleYear': vehicleYear,
      'status': status.name,
      'driverId': driverId ?? driver?.id,
    };
  }

  Vehicle copyWith({
    int? id,
    String? vehicleNumber,
    String? make,
    String? model,
    int? vehicleYear,
    VehicleStatus? status,
    DriverSummary? driver,
    int? driverId,
  }) {
    return Vehicle(
      id: id ?? this.id,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      make: make ?? this.make,
      model: model ?? this.model,
      vehicleYear: vehicleYear ?? this.vehicleYear,
      status: status ?? this.status,
      driver: driver ?? this.driver,
      driverId: driverId ?? this.driverId,
      documentCount: documentCount,
      expiredDocumentCount: expiredDocumentCount,
      expiringSoonDocumentCount: expiringSoonDocumentCount,
      maintenanceCount: maintenanceCount,
      totalMaintenanceCost: totalMaintenanceCost,
      lastMaintenanceDate: lastMaintenanceDate,
    );
  }
}
