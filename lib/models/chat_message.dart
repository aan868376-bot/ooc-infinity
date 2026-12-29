class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.imageUrl,
  });

  final String id;
  final String role;
  final String content;
  final DateTime createdAt;
  final String? imageUrl;

  Map<String, Object?> toJson() => {
        'id': id,
        'role': role,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        'imageUrl': imageUrl,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawDate = json['createdAt'];
    return ChatMessage(
      id: json['id'] is String ? json['id'] as String : '',
      role: json['role'] is String ? json['role'] as String : 'user',
      content: json['content'] is String ? json['content'] as String : '',
      createdAt: rawDate is String
          ? DateTime.tryParse(rawDate) ?? DateTime.fromMillisecondsSinceEpoch(0)
          : DateTime.fromMillisecondsSinceEpoch(0),
      imageUrl: json['imageUrl'] is String ? json['imageUrl'] as String : null,
    );
  }
}
