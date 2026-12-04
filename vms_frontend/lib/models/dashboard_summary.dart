import 'maintenance_record.dart';
import 'vehicle_document.dart';

class DashboardSummary {
  final int totalVehicles;
  final int activeVehicles;
  final int inactiveVehicles;
  final int maintenanceVehicles;
  final int assignedVehicles;
  final int unassignedVehicles;

  final int totalDrivers;
  final int activeDrivers;

  final int totalDocuments;
  final int expiredDocuments;
  final int expiringSoonDocuments;
  final int validDocuments;

  final int totalMaintenanceRecords;
  final double totalMaintenanceCost;
  final double monthlyMaintenanceCost;

  final Map<String, int> makeDistribution;
  final Map<String, double> maintenanceCostByType;
  final List<String> distinctMakes;
  final List<VehicleDocument> upcomingExpiringDocuments;
  final List<MaintenanceRecord> recentMaintenance;

  DashboardSummary({
    this.totalVehicles = 0,
    this.activeVehicles = 0,
    this.inactiveVehicles = 0,
    this.maintenanceVehicles = 0,
    this.assignedVehicles = 0,
    this.unassignedVehicles = 0,
    this.totalDrivers = 0,
    this.activeDrivers = 0,
    this.totalDocuments = 0,
    this.expiredDocuments = 0,
    this.expiringSoonDocuments = 0,
    this.validDocuments = 0,
    this.totalMaintenanceRecords = 0,
    this.totalMaintenanceCost = 0.0,
    this.monthlyMaintenanceCost = 0.0,
    this.makeDistribution = const {},
    this.maintenanceCostByType = const {},
    this.distinctMakes = const [],
    this.upcomingExpiringDocuments = const [],
    this.recentMaintenance = const [],
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final rawMakeDist = (json['makeDistribution'] as Map<String, dynamic>? ?? {});
    final makeDist = rawMakeDist.map((k, v) => MapEntry(k, (v as num).toInt()));

    final rawCostByType = (json['maintenanceCostByType'] as Map<String, dynamic>? ?? {});
    final costByType = rawCostByType.map((k, v) => MapEntry(k, (v as num).toDouble()));

    final makes = (json['distinctMakes'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();

    final expiringDocs = (json['upcomingExpiringDocuments'] as List<dynamic>? ?? [])
        .map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>))
        .toList();

    final recentMaint = (json['recentMaintenance'] as List<dynamic>? ?? [])
        .map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>))
        .toList();

    return DashboardSummary(
      totalVehicles: (json['totalVehicles'] as num?)?.toInt() ?? 0,
      activeVehicles: (json['activeVehicles'] as num?)?.toInt() ?? 0,
      inactiveVehicles: (json['inactiveVehicles'] as num?)?.toInt() ?? 0,
      maintenanceVehicles: (json['maintenanceVehicles'] as num?)?.toInt() ?? 0,
      assignedVehicles: (json['assignedVehicles'] as num?)?.toInt() ?? 0,
      unassignedVehicles: (json['unassignedVehicles'] as num?)?.toInt() ?? 0,
      totalDrivers: (json['totalDrivers'] as num?)?.toInt() ?? 0,
      activeDrivers: (json['activeDrivers'] as num?)?.toInt() ?? 0,
      totalDocuments: (json['totalDocuments'] as num?)?.toInt() ?? 0,
      expiredDocuments: (json['expiredDocuments'] as num?)?.toInt() ?? 0,
      expiringSoonDocuments: (json['expiringSoonDocuments'] as num?)?.toInt() ?? 0,
      validDocuments: (json['validDocuments'] as num?)?.toInt() ?? 0,
      totalMaintenanceRecords: (json['totalMaintenanceRecords'] as num?)?.toInt() ?? 0,
      totalMaintenanceCost: (json['totalMaintenanceCost'] as num?)?.toDouble() ?? 0.0,
      monthlyMaintenanceCost: (json['monthlyMaintenanceCost'] as num?)?.toDouble() ?? 0.0,
      makeDistribution: makeDist,
      maintenanceCostByType: costByType,
      distinctMakes: makes,
      upcomingExpiringDocuments: expiringDocs,
      recentMaintenance: recentMaint,
    );
  }
}
