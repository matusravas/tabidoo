class PlaylistModel {
  final int id;
  final String name;
  final int songCount;

  PlaylistModel({
    required this.id,
    required this.name,
    this.songCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
    };
  }

  factory PlaylistModel.fromMap(Map<String, dynamic> map) {
    return PlaylistModel(
      id: map['id'],
      name: map['name'],
      songCount: map['song_count'] ?? 0,
    );
  }
}
