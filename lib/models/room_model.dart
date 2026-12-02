class RoomModel {
  final int? roomId;
  final String roomName;
  final int capacity;
  final String status;
  final String location;

  RoomModel({
    this.roomId,
    required this.roomName,
    required this.capacity,
    this.status = 'Available',
    required this.location,
  });

  Map<String, dynamic> toMap() {
    return {
      if (roomId != null) 'room_id': roomId,
      'room_name': roomName,
      'capacity': capacity,
      'status': status,
      'location': location,
    };
  }

  factory RoomModel.fromMap(Map<String, dynamic> map) {
    return RoomModel(
      roomId: map['room_id'] as int?,
      roomName: map['room_name'] as String,
      capacity: map['capacity'] as int,
      status: (map['status'] as String?) ?? 'Available',
      location: map['location'] as String,
    );
  }

  RoomModel copyWith({
    int? roomId,
    String? roomName,
    int? capacity,
    String? status,
    String? location
  }) {
    return RoomModel(
      roomId: roomId ?? this.roomId,
      roomName: roomName ?? this.roomName,
      capacity: capacity ?? this.capacity,
      status: status ?? this.status,
      location: location ?? this.location,
    );
  }
}