class TripHistoryEntry {
  const TripHistoryEntry({
    required this.id,
    required this.originId,
    required this.originName,
    required this.destinationId,
    required this.destinationName,
    required this.modeName,
    required this.durationMinutes,
    required this.fare,
    required this.createdAt,
  });

  final String id;
  final String originId;
  final String originName;
  final String destinationId;
  final String destinationName;
  final String modeName;
  final int durationMinutes;
  final double fare;
  final DateTime createdAt;

  Map<String, Object> toJson() => {
    'id': id,
    'originId': originId,
    'originName': originName,
    'destinationId': destinationId,
    'destinationName': destinationName,
    'modeName': modeName,
    'durationMinutes': durationMinutes,
    'fare': fare,
    'createdAt': createdAt.toIso8601String(),
  };

  factory TripHistoryEntry.fromJson(Map<String, dynamic> json) {
    return TripHistoryEntry(
      id: json['id'] as String,
      originId: json['originId'] as String,
      originName: json['originName'] as String,
      destinationId: json['destinationId'] as String,
      destinationName: json['destinationName'] as String,
      modeName: json['modeName'] as String,
      durationMinutes: (json['durationMinutes'] as num).toInt(),
      fare: (json['fare'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
