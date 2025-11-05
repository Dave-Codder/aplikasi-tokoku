// region.dart
class Region {
  final String id;
  final String name;
  final String? altName;
  final double? latitude;
  final double? longitude;
  List<Regency> regencies; // Removed 'final' to allow mutation

  Region({
    required this.id,
    required this.name,
    this.altName,
    this.latitude,
    this.longitude,
    required this.regencies,
  });

  factory Region.fromJson(Map<String, dynamic> json) {
    return Region(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String,
      altName: json['alt_name'] as String?,
      latitude:
          json['latitude'] != null
              ? double.parse(json['latitude'].toString())
              : null,
      longitude:
          json['longitude'] != null
              ? double.parse(json['longitude'].toString())
              : null,
      regencies:
          (json['regencies'] as List<dynamic>? ?? [])
              .map((reg) => Regency.fromJson(reg as Map<String, dynamic>))
              .toList(),
    );
  }
}

class Regency {
  final String id;
  final String provinceId;
  final String name;
  final String? altName;
  final double? latitude;
  final double? longitude;
  final List<District> districts;

  Regency({
    required this.id,
    required this.provinceId,
    required this.name,
    this.altName,
    this.latitude,
    this.longitude,
    required this.districts,
  });

  factory Regency.fromJson(Map<String, dynamic> json) {
    return Regency(
      id: json['id']?.toString() ?? '',
      provinceId: json['province_id']?.toString() ?? '',
      name: json['name'] as String,
      altName: json['alt_name'] as String?,
      latitude:
          json['latitude'] != null
              ? double.parse(json['latitude'].toString())
              : null,
      longitude:
          json['longitude'] != null
              ? double.parse(json['longitude'].toString())
              : null,
      districts:
          (json['districts'] as List<dynamic>? ?? [])
              .map((dis) => District.fromJson(dis as Map<String, dynamic>))
              .toList(),
    );
  }
}

class District {
  final String id;
  final String regencyId;
  final String name;
  final String? altName;
  final double? latitude;
  final double? longitude;
  final List<Village> villages;

  District({
    required this.id,
    required this.regencyId,
    required this.name,
    this.altName,
    this.latitude,
    this.longitude,
    required this.villages,
  });

  factory District.fromJson(Map<String, dynamic> json) {
    return District(
      id: json['id']?.toString() ?? '',
      regencyId: json['regency_id']?.toString() ?? '',
      name: json['name'] as String,
      altName: json['alt_name'] as String?,
      latitude:
          json['latitude'] != null
              ? double.parse(json['latitude'].toString())
              : null,
      longitude:
          json['longitude'] != null
              ? double.parse(json['longitude'].toString())
              : null,
      villages:
          (json['villages'] as List<dynamic>? ?? [])
              .map((vil) => Village.fromJson(vil))
              .toList(),
    );
  }
}

class Village {
  final String id;
  final String name;

  Village({required this.id, required this.name});

  factory Village.fromJson(dynamic json) {
    if (json is String) {
      return Village(id: json, name: json);
    }
    return Village(
      id: json['id']?.toString() ?? json['name'].toString(),
      name: json['name'] as String,
    );
  }
}