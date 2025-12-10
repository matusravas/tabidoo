class TabModel {
  final String id;
  final String title;
  final String artist;
  final String url;
  final String type;
  final double rating;
  final int votes;
  final String? content; // Nullable, fetched only when viewing
  final bool isFavorite;
  final int createdAt; // Timestamp in milliseconds
  final String source; // 'ultimate' or 'supermusic'

  TabModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.url,
    required this.type,
    this.rating = 0.0,
    this.votes = 0,
    this.content,
    this.isFavorite = false,
    int? createdAt,
    this.source = 'ultimate',
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'url': url,
      'type': type,
      'rating': rating,
      'votes': votes,
      'content': content,
      'is_favorite': isFavorite ? 1 : 0,
      'created_at': createdAt,
      'source': source,
    };
  }

  factory TabModel.fromMap(Map<String, dynamic> map) {
    return TabModel(
      id: map['id'],
      title: map['title'],
      artist: map['artist'],
      url: map['url'],
      type: map['type'],
      rating: map['rating']?.toDouble() ?? 0.0,
      votes: map['votes']?.toInt() ?? 0,
      content: map['content'],
      isFavorite: map['is_favorite'] == 1,
      createdAt: map['created_at'],
      source: map['source'] ?? 'ultimate',
    );
  }
  TabModel copyWith({
    String? id,
    String? title,
    String? artist,
    String? url,
    String? type,
    double? rating,
    int? votes,
    String? content,
    bool? isFavorite,
    int? createdAt,
    String? source,
  }) {
    return TabModel(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      url: url ?? this.url,
      type: type ?? this.type,
      rating: rating ?? this.rating,
      votes: votes ?? this.votes,
      content: content ?? this.content,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      source: source ?? this.source,
    );
  }
}
