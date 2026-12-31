class OfficeConfig {
  const OfficeConfig({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
  });

  final String name;
  final double latitude;
  final double longitude;
  final double radiusMeters;

  factory OfficeConfig.fromJson(Map<String, dynamic> json) {
    return OfficeConfig(
      name: json['name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      radiusMeters: (json['radiusMeters'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'latitude': latitude,
        'longitude': longitude,
        'radiusMeters': radiusMeters,
      };
}

class Employee {
  const Employee({
    required this.id,
    required this.name,
    required this.department,
    required this.timezone,
    required this.office,
  });

  final String id;
  final String name;
  final String department;
  final String timezone;
  final OfficeConfig office;

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'] as String,
      name: json['name'] as String,
      department: json['department'] as String,
      timezone: json['timezone'] as String,
      office: OfficeConfig.fromJson(
        Map<String, dynamic>.from(json['office'] as Map),
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'department': department,
        'timezone': timezone,
        'office': office.toJson(),
      };
}
