class Vehicle {
  final int? id;
  final String vehicleNumber;
  final String make;
  final String model;
  final int vehicleYear;

  Vehicle({
    this.id,
    required this.vehicleNumber,
    required this.make,
    required this.model,
    required this.vehicleYear,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id']?.toString() ?? ''),
      vehicleNumber: json['vehicleNumber']?.toString() ?? '',
      make: json['make']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      vehicleYear: json['vehicleYear'] is int
          ? json['vehicleYear']
          : int.tryParse(json['vehicleYear']?.toString() ?? '') ?? DateTime.now().year,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'vehicleNumber': vehicleNumber.trim(),
      'make': make.trim(),
      'model': model.trim(),
      'vehicleYear': vehicleYear,
    };
  }

  Vehicle copyWith({
    int? id,
    String? vehicleNumber,
    String? make,
    String? model,
    int? vehicleYear,
  }) {
    return Vehicle(
      id: id ?? this.id,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      make: make ?? this.make,
      model: model ?? this.model,
      vehicleYear: vehicleYear ?? this.vehicleYear,
    );
  }
}
