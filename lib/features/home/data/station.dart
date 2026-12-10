import 'package:material_ui/material_ui.dart';

/// One metro station. lat/lng are 0.0 until filled in from Google Maps.
@immutable
class Station {
  const Station({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
  });

  factory Station.fromMap(Map<String, dynamic> map) => Station(
    id: map['id'] as int,
    name: map['name'] as String,
    lat: (map['lat'] as num).toDouble(),
    lng: (map['lng'] as num).toDouble(),
  );

  final int id;
  final String name;
  final double lat;
  final double lng;

  /// True while the coordinates are still the 0.0 placeholders.
  bool get hasLocation => lat != 0 || lng != 0;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'lat': lat,
    'lng': lng,
  };

  @override
  bool operator ==(Object other) =>
      other is Station &&
      other.id == id &&
      other.name == name &&
      other.lat == lat &&
      other.lng == lng;

  @override
  int get hashCode => Object.hash(id, name, lat, lng);
}
