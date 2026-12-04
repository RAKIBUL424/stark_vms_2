// ignore_for_file: constant_identifier_names

import 'package:flutter/material.dart';

enum VehicleStatus {
  ACTIVE,
  INACTIVE,
  MAINTENANCE;

  static VehicleStatus fromString(String? value) {
    return VehicleStatus.values.firstWhere(
      (e) => e.name == value?.toUpperCase(),
      orElse: () => VehicleStatus.ACTIVE,
    );
  }

  String get label {
    switch (this) {
      case VehicleStatus.ACTIVE:
        return 'Active';
      case VehicleStatus.INACTIVE:
        return 'Inactive';
      case VehicleStatus.MAINTENANCE:
        return 'Maintenance';
    }
  }

  Color get color {
    switch (this) {
      case VehicleStatus.ACTIVE:
        return const Color(0xFF059669);
      case VehicleStatus.INACTIVE:
        return const Color(0xFF64748B);
      case VehicleStatus.MAINTENANCE:
        return const Color(0xFFD97706);
    }
  }

  IconData get icon {
    switch (this) {
      case VehicleStatus.ACTIVE:
        return Icons.check_circle_rounded;
      case VehicleStatus.INACTIVE:
        return Icons.pause_circle_rounded;
      case VehicleStatus.MAINTENANCE:
        return Icons.build_circle_rounded;
    }
  }
}

enum DriverStatus {
  ACTIVE,
  INACTIVE,
  ON_LEAVE;

  static DriverStatus fromString(String? value) {
    return DriverStatus.values.firstWhere(
      (e) => e.name == value?.toUpperCase(),
      orElse: () => DriverStatus.ACTIVE,
    );
  }

  String get label {
    switch (this) {
      case DriverStatus.ACTIVE:
        return 'Active';
      case DriverStatus.INACTIVE:
        return 'Inactive';
      case DriverStatus.ON_LEAVE:
        return 'On Leave';
    }
  }

  Color get color {
    switch (this) {
      case DriverStatus.ACTIVE:
        return const Color(0xFF059669);
      case DriverStatus.INACTIVE:
        return const Color(0xFF64748B);
      case DriverStatus.ON_LEAVE:
        return const Color(0xFFD97706);
    }
  }
}

enum DocumentType {
  REGISTRATION,
  TAX_TOKEN,
  INSURANCE,
  FITNESS_CERTIFICATE,
  ROUTE_PERMIT,
  POLLUTION_CERTIFICATE,
  OTHER;

  static DocumentType fromString(String? value) {
    return DocumentType.values.firstWhere(
      (e) => e.name == value?.toUpperCase(),
      orElse: () => DocumentType.OTHER,
    );
  }

  String get label {
    switch (this) {
      case DocumentType.REGISTRATION:
        return 'Registration';
      case DocumentType.TAX_TOKEN:
        return 'Tax Token';
      case DocumentType.INSURANCE:
        return 'Insurance';
      case DocumentType.FITNESS_CERTIFICATE:
        return 'Fitness Certificate';
      case DocumentType.ROUTE_PERMIT:
        return 'Route Permit';
      case DocumentType.POLLUTION_CERTIFICATE:
        return 'Pollution Certificate';
      case DocumentType.OTHER:
        return 'Other';
    }
  }
}

enum ExpiryStatus {
  VALID,
  EXPIRING_SOON,
  EXPIRED,
  NO_EXPIRY;

  static ExpiryStatus fromString(String? value) {
    return ExpiryStatus.values.firstWhere(
      (e) => e.name == value?.toUpperCase(),
      orElse: () => ExpiryStatus.NO_EXPIRY,
    );
  }

  String get label {
    switch (this) {
      case ExpiryStatus.VALID:
        return 'Valid';
      case ExpiryStatus.EXPIRING_SOON:
        return 'Expiring Soon';
      case ExpiryStatus.EXPIRED:
        return 'Expired';
      case ExpiryStatus.NO_EXPIRY:
        return 'No Expiry';
    }
  }

  Color get color {
    switch (this) {
      case ExpiryStatus.VALID:
        return const Color(0xFF059669);
      case ExpiryStatus.EXPIRING_SOON:
        return const Color(0xFFD97706);
      case ExpiryStatus.EXPIRED:
        return const Color(0xFFE11D48);
      case ExpiryStatus.NO_EXPIRY:
        return const Color(0xFF64748B);
    }
  }
}

enum MaintenanceType {
  ROUTINE_SERVICE,
  OIL_CHANGE,
  TIRE_SERVICE,
  BRAKE_SERVICE,
  ENGINE_REPAIR,
  BATTERY_ELECTRICAL,
  AC_COOLING,
  BODY_PAINT,
  INSPECTION,
  OTHER;

  static MaintenanceType fromString(String? value) {
    return MaintenanceType.values.firstWhere(
      (e) => e.name == value?.toUpperCase(),
      orElse: () => MaintenanceType.OTHER,
    );
  }

  String get label {
    switch (this) {
      case MaintenanceType.ROUTINE_SERVICE:
        return 'Routine Service';
      case MaintenanceType.OIL_CHANGE:
        return 'Oil Change';
      case MaintenanceType.TIRE_SERVICE:
        return 'Tire Service';
      case MaintenanceType.BRAKE_SERVICE:
        return 'Brake Service';
      case MaintenanceType.ENGINE_REPAIR:
        return 'Engine Repair';
      case MaintenanceType.BATTERY_ELECTRICAL:
        return 'Battery / Electrical';
      case MaintenanceType.AC_COOLING:
        return 'AC & Cooling';
      case MaintenanceType.BODY_PAINT:
        return 'Body & Paint';
      case MaintenanceType.INSPECTION:
        return 'Inspection';
      case MaintenanceType.OTHER:
        return 'Other';
    }
  }
}
