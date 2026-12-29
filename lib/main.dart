import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';

import 'core/backup_codec.dart';
import 'core/input_validation.dart';
import 'models/app_data.dart';
import 'models/character.dart';
import 'models/chat_message.dart';
import 'services/ai_client.dart';
import 'services/app_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const OocInfinityApp());
}

class OocInfinityApp extends StatelessWidget {
  const OocInfinityApp({super.key});

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF101019);
    const accent = Color(0xFFCEAEFF);
    return MaterialApp(
      title: 'OOC Infinity',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
          surface: const Color(0xFF201F30),
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF201F30),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF3A354E)),
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF201F30),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AppRepository _repository = AppRepository();
  final AiClient _aiClient = AiClient();

  AppData? _data;
  String _selectedCharacterId = '';
  bool _loading = true;
  bool _sending = false;
  bool _apiKeyConfigured = false;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _aiClient.close();
    super.dispose();
  }

  Future<void> _initialize() async {
    try {
      final data = await _repository.load();
      final key = await _repository.readApiKey();
      if (!mounted) return;
      setState(() {
        _data = data;
        _selectedCharacterId = data.characters.first.id;
        _apiKeyConfigured = key != null && key.trim().isNotEmpty;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage('Không thể đọc dữ liệu ứng dụng: $error');
    }
  }

  AppData get _appData => _data ?? AppData.initial();

  Character get _selectedCharacter {
    return _appData.characters.firstWhere(
      (item) => item.id == _selectedCharacterId,
      orElse: () => _appData.characters.first,
    );
  }

  List<ChatMessage> get _currentMessages =>
      _appData.conversations.putIfAbsent(
        _selectedCharacterId,
        () => <ChatMessage>[],
      );

  Future<void> _persist() async {
    if (_data != null) await _repository.save(_appData);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _setting(String key, String fallback) =>
      _appData.settings[key] ?? fallback;

  Future<void> _selectCharacter(String id) async {
    if (_selectedCharacterId == id) return;
    setState(() => _selectedCharacterId = id);
  }

  Future<void> _sendMessage(String value) async {
    final text = value.trim();
    if (text.isEmpty || _sending) return;

    final conversationId = _selectedCharacterId;
    final character = _selectedCharacter;
    final memory = _appData.memories[conversationId] ?? '';
    final conversation = _appData.conversations.putIfAbsent(
      conversationId,
      () => <ChatMessage>[],
    );
    final key = await _repository.readApiKey();
    if (!mounted) return;
    if (key == null || key.trim().isEmpty) {
      _showMessage('Trước tiên hãy cấu hình API key trong mục Cài đặt.');
      setState(() => _index = 3);
      return;
    }

    setState(() {
      conversation.add(
        ChatMessage(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          role: 'user',
          content: text,
          createdAt: DateTime.now(),
        ),
      );
      _sending = true;
    });
    await _persist();

    try {
      final reply = await _aiClient.sendChat(
        baseUrl: _setting('baseUrl', 'https://api.openai.com/v1'),
        model: _setting('chatModel', 'gpt-4o-mini'),
        apiKey: key,
        character: character,
        memory: memory,
        history: List<ChatMessage>.of(conversation),
      );
      if (!mounted) return;
      setState(() {
        conversation.add(
          ChatMessage(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            role: 'assistant',
            content: reply,
            createdAt: DateTime.now(),
          ),
        );
      });
      await _persist();
    } catch (error) {
      _showMessage('Không thể nhận phản hồi AI: $error');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _generateImage(String prompt) async {
    final text = prompt.trim();
    if (text.isEmpty || _sending) return;

    final conversationId = _selectedCharacterId;
    final conversation = _appData.conversations.putIfAbsent(
      conversationId,
      () => <ChatMessage>[],
    );
    final key = await _repository.readApiKey();
    if (!mounted) return;
    if (key == null || key.trim().isEmpty) {
      _showMessage('Hãy cấu hình API key trong mục Cài đặt trước.');
      setState(() => _index = 3);
      return;
    }

    setState(() => _sending = true);
    try {
      final image = await _aiClient.generateImage(
        baseUrl: _setting('baseUrl', 'https://api.openai.com/v1'),
        model: _setting('imageModel', 'gpt-image-1'),
        apiKey: key,
        prompt: text,
      );
      if (!mounted) return;
      setState(() {
        conversation.add(
          ChatMessage(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            role: 'image',
            content: text,
            imageUrl: image,
            createdAt: DateTime.now(),
          ),
        );
      });
      await _persist();
      _showMessage('Đã nhận ảnh từ nhà cung cấp AI.');
    } catch (error) {
      _showMessage('Không thể tạo ảnh: $error');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _showImagePrompt() async {
    final controller = TextEditingController();
    final prompt = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tạo ảnh AI'),
        content: TextField(
          controller: controller,
          minLines: 2,
          maxLines: 5,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Mô tả hình ảnh bạn muốn tạo...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Tạo ảnh'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (prompt != null && prompt.trim().isNotEmpty) {
      await _generateImage(prompt);
    }
  }

  Future<void> _editCharacter([Character? existing]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final description =
        TextEditingController(text: existing?.description ?? '');
    final personality =
        TextEditingController(text: existing?.personality ?? '');

    final result = await showDialog<Character>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? 'Tạo nhân vật' : 'Sửa nhân vật'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Tên nhân vật'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Mô tả'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: personality,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Tính cách'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              if (name.text.trim().isEmpty) return;
              Navigator.pop(
                dialogContext,
                Character(
                  id: existing?.id ??
                      DateTime.now().microsecondsSinceEpoch.toString(),
                  name: name.text.trim(),
                  description: description.text.trim(),
                  personality: personality.text.trim(),
                  avatarPath: existing?.avatarPath,
                ),
              );
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    name.dispose();
    description.dispose();
    personality.dispose();

    if (result == null) return;
    setState(() {
      final index =
          _appData.characters.indexWhere((item) => item.id == result.id);
      if (index >= 0) {
        _appData.characters[index] = result;
      } else {
        _appData.characters.add(result);
        _selectedCharacterId = result.id;
      }
    });
    await _persist();
    _showMessage('Đã lưu nhân vật ${result.name}.');
  }

  Future<void> _deleteCharacter(Character character) async {
    if (_appData.characters.length <= 1) {
      _showMessage('Cần giữ lại ít nhất một nhân vật.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa nhân vật?'),
        content: Text(
          'Xóa ${character.name} cùng lịch sử trò chuyện và trí nhớ riêng của nhân vật này?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _appData.characters.removeWhere((item) => item.id == character.id);
      _appData.conversations.remove(character.id);
      _appData.memories.remove(character.id);
      if (_selectedCharacterId == character.id) {
        _selectedCharacterId = _appData.characters.first.id;
      }
    });
    await _persist();
    _showMessage('Đã xóa nhân vật.');
  }

  Future<void> _saveMemory(String characterId, String memory) async {
    setState(() {
      if (memory.trim().isEmpty) {
        _appData.memories.remove(characterId);
      } else {
        _appData.memories[characterId] = memory.trim();
      }
    });
    await _persist();
    _showMessage('Đã lưu trí nhớ cho câu chuyện.');
  }

  Future<void> _configureAi() async {
    final baseUrl = TextEditingController(
      text: _setting('baseUrl', 'https://api.openai.com/v1'),
    );
    final chatModel = TextEditingController(
      text: _setting('chatModel', 'gpt-4o-mini'),
    );
    final imageModel = TextEditingController(
      text: _setting('imageModel', 'gpt-image-1'),
    );
    final apiKey = TextEditingController();

    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cấu hình nhà cung cấp AI'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: baseUrl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: 'API Base URL',
                  hintText: 'https://api.openai.com/v1',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: chatModel,
                decoration: const InputDecoration(labelText: 'Chat model'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: imageModel,
                decoration: const InputDecoration(labelText: 'Image model'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: apiKey,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: _apiKeyConfigured
                      ? 'API key mới (để trống để giữ khóa cũ)'
                      : 'API key',
                  helperText: 'Khóa được lưu trong vùng bảo mật của thiết bị.',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              if (!InputValidation.isValidHttpUrl(baseUrl.text) ||
                  chatModel.text.trim().isEmpty ||
                  imageModel.text.trim().isEmpty) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Kiểm tra URL và tên model trước khi lưu.'),
                  ),
                );
                return;
              }
              if (apiKey.text.trim().isNotEmpty &&
                  !InputValidation.isValidApiKey(apiKey.text)) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(content: Text('API key không hợp lệ.')),
                );
                return;
              }
              Navigator.pop(dialogContext, {
                'baseUrl': baseUrl.text.trim(),
                'chatModel': chatModel.text.trim(),
                'imageModel': imageModel.text.trim(),
                'apiKey': apiKey.text.trim(),
              });
            },
            child: const Text('Lưu cấu hình'),
          ),
        ],
      ),
    );

    baseUrl.dispose();
    chatModel.dispose();
    imageModel.dispose();
    apiKey.dispose();

    if (values == null) return;
    setState(() {
      _appData.settings['baseUrl'] = values['baseUrl']!;
      _appData.settings['chatModel'] = values['chatModel']!;
      _appData.settings['imageModel'] = values['imageModel']!;
    });
    if (values['apiKey']!.isNotEmpty) {
      await _repository.saveApiKey(values['apiKey']!);
      if (mounted) setState(() => _apiKeyConfigured = true);
    }
    await _persist();
    _showMessage('Đã lưu cấu hình AI. API key không được đưa vào bản sao lưu.');
  }

  Future<void> _removeApiKey() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa API key?'),
        content: const Text(
          'Bạn sẽ cần nhập lại API key trước khi sử dụng các tính năng AI.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa khóa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _repository.deleteApiKey();
      if (mounted) setState(() => _apiKeyConfigured = false);
      _showMessage('Đã xóa API key khỏi thiết bị.');
    }
  }

  Future<void> _exportBackup() async {
    try {
      final backup = BackupCodec.encode(_appData);
      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;
      final output = await FilePicker.saveFile(
        dialogTitle: 'Lưu bản sao lưu OOC Infinity',
        fileName: 'ooc-infinity-$timestamp.json',
        bytes: utf8.encode(backup),
      );
      if (!mounted) return;
      if (output == null) {
        _showMessage('Đã hủy lưu bản sao lưu.');
      } else {
        _showMessage(
          'Đã lưu bản sao lưu JSON. API key không được xuất ra tệp.',
        );
      }
    } catch (error) {
      _showMessage('Không thể lưu bản sao lưu: $error');
    }
  }

  Future<void> _importBackup() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (!mounted || file == null) return;

      const maxBackupBytes = 50 * 1024 * 1024;
      final length = await file.length();
      if (!mounted) return;
      if (length != null && length > maxBackupBytes) {
        _showMessage('Tệp sao lưu vượt quá giới hạn 50 MB.');
        return;
      }

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > maxBackupBytes) {
        _showMessage('Tệp sao lưu vượt quá giới hạn 50 MB.');
        return;
      }
      final source = utf8.decode(bytes);
      final restored = BackupCodec.decode(source);

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Xác nhận khôi phục'),
          content: Text(
            'Tệp "${file.name}" có ${restored.characters.length} nhân vật. Dữ liệu hiện tại sẽ được thay thế. API key trên thiết bị sẽ được giữ nguyên.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Quay lại'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Khôi phục'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;

      setState(() {
        _data = restored;
        _selectedCharacterId = restored.characters.first.id;
      });
      await _persist();
      _showMessage('Đã khôi phục dữ liệu từ tệp JSON.');
    } on FormatException catch (error) {
      _showMessage('Tệp JSON không hợp lệ: $error');
    } catch (error) {
      _showMessage('Không thể đọc hoặc khôi phục bản sao lưu: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator.adaptive()),
      );
    }
    if (_data == null || _appData.characters.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('Không thể khởi tạo dữ liệu OOC Infinity.')),
      );
    }

    final pages = <Widget>[
      ChatPage(
        characters: _appData.characters,
        selectedCharacterId: _selectedCharacterId,
        messages: List<ChatMessage>.of(_currentMessages),
        isSending: _sending,
        onSelectCharacter: _selectCharacter,
        onSend: _sendMessage,
        onGenerateImage: _showImagePrompt,
      ),
      CharactersPage(
        characters: _appData.characters,
        onAdd: () => _editCharacter(),
        onEdit: _editCharacter,
        onDelete: _deleteCharacter,
      ),
      MemoryPage(
        characters: _appData.characters,
        selectedCharacterId: _selectedCharacterId,
        memory: _appData.memories[_selectedCharacterId] ?? '',
        onSelectCharacter: _selectCharacter,
        onSave: _saveMemory,
      ),
      SettingsPage(
        baseUrl: _setting('baseUrl', 'https://api.openai.com/v1'),
        chatModel: _setting('chatModel', 'gpt-4o-mini'),
        imageModel: _setting('imageModel', 'gpt-image-1'),
        apiKeyConfigured: _apiKeyConfigured,
        onConfigureAi: _configureAi,
        onRemoveApiKey: _removeApiKey,
        onExportBackup: _exportBackup,
        onImportBackup: _importBackup,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _index, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Trò chuyện',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Nhân vật',
          ),
          NavigationDestination(
            icon: Icon(Icons.psychology_outlined),
            selectedIcon: Icon(Icons.psychology),
            label: 'Trí nhớ',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Cài đặt',
          ),
        ],
      ),
    );
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage({
    required this.characters,
    required this.selectedCharacterId,
    required this.messages,
    required this.isSending,
    required this.onSelectCharacter,
    required this.onSend,
    required this.onGenerateImage,
    super.key,
  });

  final List<Character> characters;
  final String selectedCharacterId;
  final List<ChatMessage> messages;
  final bool isSending;
  final ValueChanged<String> onSelectCharacter;
  final Future<void> Function(String) onSend;
  final VoidCallback onGenerateImage;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text;
    if (text.trim().isEmpty || widget.isSending) return;
    _controller.clear();
    await widget.onSend(text);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.characters.firstWhere(
      (item) => item.id == widget.selectedCharacterId,
      orElse: () => widget.characters.first,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 10),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Color(0xFF34264A),
                child: Icon(Icons.auto_awesome, color: Color(0xFFCEAEFF)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OOC Infinity',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      'Đang trò chuyện với ${selected.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Chọn nhân vật',
                icon: const Icon(Icons.person_search_outlined),
                onSelected: widget.onSelectCharacter,
                itemBuilder: (context) => widget.characters
                    .map(
                      (item) => PopupMenuItem<String>(
                        value: item.id,
                        child: Text(item.name),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: widget.messages.isEmpty
              ? const _WelcomePanel()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: widget.messages.length,
                  itemBuilder: (context, index) =>
                      _MessageBubble(message: widget.messages[index]),
                ),
        ),
        if (widget.isSending) const LinearProgressIndicator(minHeight: 2),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'Tạo ảnh AI',
                onPressed:
                    widget.isSending ? null : widget.onGenerateImage,
                icon: const Icon(Icons.image_search_outlined),
              ),
              Expanded(
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 5,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(
                    hintText: 'Viết lời thoại hoặc hành động...',
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                tooltip: 'Gửi tin nhắn',
                onPressed: widget.isSending ? null : _submit,
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  Widget _buildImage() {
    final source = message.imageUrl!;
    if (source.startsWith('data:image/')) {
      final separator = source.indexOf(',');
      if (separator < 0) {
        return const SizedBox(
          width: 250,
          height: 100,
          child: Center(child: Text('Dữ liệu ảnh không hợp lệ.')),
        );
      }
      try {
        return Image.memory(
          base64Decode(source.substring(separator + 1)),
          width: 280,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stack) => const SizedBox(
            width: 250,
            height: 100,
            child: Center(child: Text('Không giải mã được ảnh.')),
          ),
        );
      } on FormatException {
        return const SizedBox(
          width: 250,
          height: 100,
          child: Center(child: Text('Dữ liệu ảnh không hợp lệ.')),
        );
      }
    }
    return Image.network(
      source,
      width: 280,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stack) => const SizedBox(
        width: 250,
        height: 100,
        child: Center(child: Text('Không tải được ảnh.')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    final isImage = message.role == 'image' && message.imageUrl != null;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 340),
        margin: const EdgeInsets.symmetric(vertical: 5),
        child: Card(
          color: isUser ? const Color(0xFF43315D) : const Color(0xFF201F30),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isImage) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _buildImage(),
                  ),
                  const SizedBox(height: 8),
                  Text('Prompt: ${message.content}'),
                ] else
                  SelectableText(message.content),
                const SizedBox(height: 4),
                Text(
                  TimeOfDay.fromDateTime(message.createdAt).format(context),
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomePanel extends StatelessWidget {
  const _WelcomePanel();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.auto_awesome,
              size: 58,
              color: Color(0xFFCEAEFF),
            ),
            const SizedBox(height: 18),
            Text(
              'Câu chuyện của bạn bắt đầu từ đây',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 10),
            const Text(
              'Tạo nhân vật, lưu trí nhớ riêng cho từng câu chuyện, trò chuyện với AI và tạo hình ảnh minh họa.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class CharactersPage extends StatelessWidget {
  const CharactersPage({
    required this.characters,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final List<Character> characters;
  final VoidCallback onAdd;
  final ValueChanged<Character> onEdit;
  final ValueChanged<Character> onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _PageHeader(
          title: 'Nhân vật',
          subtitle: 'Tạo và quản lý những người đồng hành',
          icon: Icons.people_alt_outlined,
          action: IconButton(
            tooltip: 'Tạo nhân vật',
            onPressed: onAdd,
            icon: const Icon(Icons.person_add_alt_1),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            itemCount: characters.length,
            itemBuilder: (context, index) {
              final character = characters[index];
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF34264A),
                    child: Icon(Icons.person, color: Color(0xFFCEAEFF)),
                  ),
                  title: Text(character.name),
                  subtitle: Text(
                    character.description.isEmpty
                        ? character.personality
                        : character.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => onEdit(character),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onEdit(character);
                      if (value == 'delete') onDelete(character);
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                      PopupMenuItem(value: 'delete', child: Text('Xóa')),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class MemoryPage extends StatefulWidget {
  const MemoryPage({
    required this.characters,
    required this.selectedCharacterId,
    required this.memory,
    required this.onSelectCharacter,
    required this.onSave,
    super.key,
  });

  final List<Character> characters;
  final String selectedCharacterId;
  final String memory;
  final ValueChanged<String> onSelectCharacter;
  final Future<void> Function(String, String) onSave;

  @override
  State<MemoryPage> createState() => _MemoryPageState();
}

class _MemoryPageState extends State<MemoryPage> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.memory);

  @override
  void didUpdateWidget(covariant MemoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCharacterId != widget.selectedCharacterId) {
      _controller.text = widget.memory;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.characters.firstWhere(
      (item) => item.id == widget.selectedCharacterId,
      orElse: () => widget.characters.first,
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _PageHeader(
          title: 'Trí nhớ',
          subtitle: 'Ghi lại bối cảnh và sự kiện cần nhớ',
          icon: Icons.psychology_outlined,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: selected.id,
          decoration: const InputDecoration(labelText: 'Nhân vật / câu chuyện'),
          items: widget.characters
              .map(
                (item) => DropdownMenuItem(
                  value: item.id,
                  child: Text(item.name),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) widget.onSelectCharacter(value);
          },
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _controller,
          minLines: 8,
          maxLines: 16,
          decoration: const InputDecoration(
            alignLabelWithHint: true,
            labelText: 'Trí nhớ dài hạn',
            hintText:
                'Ví dụ: Hai nhân vật đã gặp nhau ở đâu? Những sự kiện quan trọng nào đã xảy ra? Có lời hứa hoặc quy tắc nào cần giữ?',
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () =>
              widget.onSave(widget.selectedCharacterId, _controller.text),
          icon: const Icon(Icons.save_outlined),
          label: const Text('Lưu trí nhớ'),
        ),
        const SizedBox(height: 8),
        const Text(
          'Nội dung ở đây được thêm vào chỉ dẫn hệ thống khi gửi tin nhắn cho nhân vật đã chọn. Đây là trí nhớ do bạn quản lý, không phải việc AI tự động ghi nhớ mọi thứ.',
          style: TextStyle(color: Colors.white60, height: 1.45),
        ),
      ],
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    required this.baseUrl,
    required this.chatModel,
    required this.imageModel,
    required this.apiKeyConfigured,
    required this.onConfigureAi,
    required this.onRemoveApiKey,
    required this.onExportBackup,
    required this.onImportBackup,
    super.key,
  });

  final String baseUrl;
  final String chatModel;
  final String imageModel;
  final bool apiKeyConfigured;
  final VoidCallback onConfigureAi;
  final VoidCallback onRemoveApiKey;
  final VoidCallback onExportBackup;
  final VoidCallback onImportBackup;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _PageHeader(
          title: 'Cài đặt',
          subtitle: 'Kết nối AI và quản lý dữ liệu',
          icon: Icons.tune,
        ),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.hub_outlined),
                title: const Text('Nhà cung cấp AI'),
                subtitle: Text(
                  '$baseUrl\nChat: $chatModel  •  Image: $imageModel',
                ),
                isThreeLine: true,
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(
                  apiKeyConfigured ? Icons.lock : Icons.lock_open,
                  color: apiKeyConfigured ? Colors.greenAccent : Colors.orangeAccent,
                ),
                title: const Text('API key'),
                subtitle: Text(
                  apiKeyConfigured
                      ? 'Đã lưu trong vùng bảo mật của thiết bị'
                      : 'Chưa cấu hình',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: onConfigureAi,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onConfigureAi,
                        child: const Text('Cấu hình AI'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Xóa API key',
                      onPressed: apiKeyConfigured ? onRemoveApiKey : null,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.backup_outlined),
                title: Text('Sao lưu và khôi phục'),
                subtitle: Text(
                  'Lưu bản sao lưu JSON vào thiết bị/Drive hoặc chọn tệp JSON để khôi phục.',
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onExportBackup,
                        icon: const Icon(Icons.copy),
                        label: const Text('Sao lưu'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onImportBackup,
                        icon: const Icon(Icons.restore),
                        label: const Text('Khôi phục'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quyền riêng tư và bảo mật',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'API key được lưu riêng bằng secure storage của thiết bị, không lưu trong bản sao lưu JSON và không được nhúng sẵn vào mã nguồn.',
                  style: TextStyle(color: Colors.white70, height: 1.45),
                ),
                SizedBox(height: 8),
                Text(
                  'Ứng dụng gửi nội dung hội thoại, chỉ dẫn nhân vật và trí nhớ đã lưu đến API endpoint bạn cấu hình. Chỉ sử dụng nhà cung cấp mà bạn tin tưởng.',
                  style: TextStyle(color: Colors.white70, height: 1.45),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'OOC Infinity • phiên bản nền tảng 0.2.1',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white54),
        ),
      ],
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.action,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 12, 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFF34264A),
            child: Icon(icon, color: const Color(0xFFCEAEFF)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}
