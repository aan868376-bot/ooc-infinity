import 'character.dart';
import 'chat_message.dart';

Map<String, dynamic> _asStringMap(Object? value) {
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return <String, dynamic>{};
}

class AppData {
  AppData({
    List<Character>? characters,
    Map<String, List<ChatMessage>>? conversations,
    Map<String, String>? memories,
    Map<String, String>? settings,
  })  : characters = characters ?? <Character>[],
        conversations = conversations ?? <String, List<ChatMessage>>{},
        memories = memories ?? <String, String>{},
        settings = settings ?? <String, String>{};

  List<Character> characters;
  Map<String, List<ChatMessage>> conversations;
  Map<String, String> memories;
  Map<String, String> settings;

  factory AppData.initial() => AppData(
        characters: const [
          Character(
            id: 'storyteller',
            name: 'Người kể chuyện',
            description: 'Một người đồng hành giúp bạn xây dựng thế giới và kể chuyện.',
            personality: 'Sáng tạo, tinh tế, tôn trọng lựa chọn của người dùng.',
          ),
        ],
        settings: const {
          'baseUrl': 'https://api.openai.com/v1',
          'chatModel': 'gpt-4o-mini',
          'imageModel': 'gpt-image-1',
        },
      );

  Map<String, dynamic> toJson() => {
        'characters': characters.map((item) => item.toJson()).toList(),
        'conversations': conversations.map(
          (key, value) => MapEntry(
            key,
            value.map((item) => item.toJson()).toList(),
          ),
        ),
        'memories': memories,
        'settings': settings,
      };

  factory AppData.fromJson(Map<String, dynamic> json) {
    final rawCharacters = json['characters'];
    final characters = rawCharacters is List
        ? rawCharacters
            .whereType<Map>()
            .map((item) => Character.fromJson(_asStringMap(item)))
            .toList()
        : <Character>[];

    final conversations = <String, List<ChatMessage>>{};
    _asStringMap(json['conversations']).forEach((key, value) {
      if (value is List) {
        conversations[key] = value
            .whereType<Map>()
            .map((item) => ChatMessage.fromJson(_asStringMap(item)))
            .toList();
      }
    });

    final memories = <String, String>{};
    _asStringMap(json['memories']).forEach((key, value) {
      if (value is String) memories[key] = value;
    });

    final settings = <String, String>{};
    _asStringMap(json['settings']).forEach((key, value) {
      if (value is String) settings[key] = value;
    });

    return AppData(
      characters: characters,
      conversations: conversations,
      memories: memories,
      settings: settings,
    );
  }
}
