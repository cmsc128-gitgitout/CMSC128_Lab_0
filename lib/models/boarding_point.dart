// Collection: boarding_points 
class BoardingPoint {
  const BoardingPoint({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.isTerminal = false,
    this.address,
    this.schedule,
  });

  final String id; // document id
  final String name;
  final double lat;
  final double lng;
  final bool isTerminal;
  final String? address;
  final String? schedule;

  factory BoardingPoint.fromMap(String id, Map<String, dynamic> map) {
    final rawSchedule = map['schedule'] as String?;
    final formattedSchedule = rawSchedule == null || rawSchedule.isEmpty
        ? null
        : rawSchedule.toLowerCase().startsWith('daily')
            ? rawSchedule
            : 'Daily • $rawSchedule';

    return BoardingPoint(
      id: id,
      name: map['name'] as String,
      lat: (map['lat'] as num).toDouble(),
      lng: (map['lng'] as num).toDouble(),
      isTerminal: map['is_terminal'] as bool? ?? false,
      address: map['address'] as String?,
      schedule: formattedSchedule,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'lat': lat,
        'lng': lng,
        'is_terminal': isTerminal,
        if (address != null) 'address': address,
        if (schedule != null) 'schedule': schedule,
      };
}