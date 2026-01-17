class Building {
  final String id;
  final String? code;
  final String name;
  final String? description;
  final double lat;
  final double lng;
  final String? imageAsset;

  Building({
    required this.id,
    this.code,
    required this.name,
    this.description,
    required this.lat,
    required this.lng,
    this.imageAsset,
  });

  static double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    final s = v.toString().trim();
    return double.tryParse(s) ?? 0.0;
  }

  factory Building.fromMap(Map<String, dynamic> map) {
    final code = map['field1'] as String?;
    final name = (map['field8'] as String?) ?? 'Unknown';

    return Building(
      id: code ?? '',
      code: code,
      name: name,
      description: null,
      // field14 = latitude (43.x) , field13 = longitude (-79.x)
      lat: _toDouble(map['field14']),
      lng: _toDouble(map['field13']),
      imageAsset: null,
    );
  }
}
