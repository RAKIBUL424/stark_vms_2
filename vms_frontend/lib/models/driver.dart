import 'enums.dart';

class DriverSummary {
  final int id;
  final String name;
  final String licenseNumber;
  final String phone;
  final DriverStatus status;

  DriverSummary({
    required this.id,
    required this.name,
    required this.licenseNumber,
    required this.phone,
    required this.status,
  });

  factory DriverSummary.fromJson(Map<String, dynamic> json) {
    return DriverSummary(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      licenseNumber: json['licenseNumber']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      status: DriverStatus.fromString(json['status']?.toString()),
    );
  }
}

class VehicleSummary {
  final int id;
  final String vehicleNumber;
  final String make;
  final String model;
  final int vehicleYear;
  final VehicleStatus status;

  VehicleSummary({
    required this.id,
    required this.vehicleNumber,
    required this.make,
    required this.model,
    required this.vehicleYear,
    required this.status,
  });

  factory VehicleSummary.fromJson(Map<String, dynamic> json) {
    return VehicleSummary(
      id: (json['id'] as num).toInt(),
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      make: json['make']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      vehicleYear: (json['vehicleYear'] as num?)?.toInt() ?? DateTime.now().year,
      status: VehicleStatus.fromString(json['status']?.toString()),
    );
  }
}

class Driver {
  final int? id;
  final String name;
  final String licenseNumber;
  final DateTime? licenseExpiryDate;
  final String phone;
  final String? email;
  final String? address;
  final DriverStatus status;
  final String? notes;
  final DateTime? createdAt;
  final bool licenseExpired;
  final bool licenseExpiringSoon;
  final List<VehicleSummary> assignedVehicles;

  Driver({
    this.id,
    required this.name,
    required this.licenseNumber,
    this.licenseExpiryDate,
    required this.phone,
    this.email,
    this.address,
    this.status = DriverStatus.ACTIVE,
    this.notes,
    this.createdAt,
    this.licenseExpired = false,
    this.licenseExpiringSoon = false,
    this.assignedVehicles = const [],
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    final assignedList = (json['assignedVehicles'] as List<dynamic>? ?? [])
        .map((e) => VehicleSummary.fromJson(e as Map<String, dynamic>))
        .toList();
    return Driver(
      id: (json['id'] as num?)?.toInt(),
      name: json['name']?.toString() ?? '',
      licenseNumber: json['licenseNumber']?.toString() ?? '',
      licenseExpiryDate: json['licenseExpiryDate'] != null
          ? DateTime.tryParse(json['licenseExpiryDate'].toString())
          : null,
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString(),
      address: json['address']?.toString(),
      status: DriverStatus.fromString(json['status']?.toString()),
      notes: json['notes']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      licenseExpired: json['licenseExpired'] as bool? ?? false,
      licenseExpiringSoon: json['licenseExpiringSoon'] as bool? ?? false,
      assignedVehicles: assignedList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name.trim(),
      'licenseNumber': licenseNumber.trim().toUpperCase(),
      if (licenseExpiryDate != null)
        'licenseExpiryDate': _formatIsoDate(licenseExpiryDate!),
      'phone': phone.trim(),
      if (email != null && email!.trim().isNotEmpty) 'email': email!.trim(),
      if (address != null && address!.trim().isNotEmpty) 'address': address!.trim(),
      'status': status.name,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }

  static String _formatIsoDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }
}
