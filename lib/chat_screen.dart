import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'auth_storage.dart';
import 'api_config.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  static const Color pageBg = Color(0xFFF5EFE8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color accentBlue = Color(0xFF567C8D);
  static const Color softBlue = Color(0xFFC8D9E6);
  static const Color textDark = Color(0xFF2F4156);
  static const Color textMuted = Color(0xFF567C8D);

  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  int? profileId;
  bool isLoading = true;
  bool isSending = false;
  String? errorText;
  XFile? selectedImage;

  List<dynamic> messages = [];

  @override
  void initState() {
    super.initState();
    loadProfileAndMessages();
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> loadProfileAndMessages() async {
    final savedProfileId = await AuthStorage.getProfileId();

    if (savedProfileId == null) {
      setState(() {
        isLoading = false;
        errorText = 'Профіль не знайдено';
      });
      return;
    }

    profileId = savedProfileId;
    await fetchMessages();
  }

  Future<void> fetchMessages() async {
    if (profileId == null) return;

    setState(() {
      isLoading = true;
      errorText = null;
    });

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/chat/messages/$profileId/'),
      );

      if (response.statusCode != 200) {
        throw Exception('Не вдалося завантажити повідомлення');
      }

      setState(() {
        messages = jsonDecode(response.body);
        isLoading = false;
      });

      _scrollToBottom();
    } catch (e) {
      setState(() {
        errorText = e.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  Future<void> pickImage(ImageSource source) async {
    if (isSending) return;

    final XFile? pickedImage = await _picker.pickImage(
      source: source,
      imageQuality: 75,
    );

    if (pickedImage == null) return;

    setState(() {
      selectedImage = pickedImage;
    });
  }

  void showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: cardWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo, color: accentBlue),
                title: const Text('Галерея'),
                onTap: () {
                  Navigator.pop(context);
                  pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: accentBlue),
                title: const Text('Камера'),
                onTap: () {
                  Navigator.pop(context);
                  pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> sendMessage() async {
    final text = messageController.text.trim();

    if ((text.isEmpty && selectedImage == null) ||
        profileId == null ||
        isSending) {
      return;
    }

    setState(() => isSending = true);

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/api/chat/messages/$profileId/'),
      );

      if (text.isNotEmpty) {
        request.fields['text'] = text;
      }

      if (selectedImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath('image', selectedImage!.path),
        );
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode != 201) {
        throw Exception('Не вдалося надіслати повідомлення');
      }

      final newMessage = jsonDecode(response.body);

      messageController.clear();

      setState(() {
        messages.add(newMessage);
        selectedImage = null;
      });

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Помилка: $e')));
    } finally {
      if (mounted) {
        setState(() => isSending = false);
      }
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 250), () {
      if (!scrollController.hasClients) return;

      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  String _formatTime(String? value) {
    if (value == null || value.isEmpty) return '';

    try {
      final dt = DateTime.parse(value).toLocal();
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    } catch (_) {
      return '';
    }
  }

  String _formatDateHeader(String? value) {
    if (value == null || value.isEmpty) return '';

    try {
      final dt = DateTime.parse(value).toLocal();
      final now = DateTime.now();

      final isToday =
          dt.year == now.year && dt.month == now.month && dt.day == now.day;

      if (isToday) return 'Сьогодні';

      return '${dt.day.toString().padLeft(2, '0')}.'
          '${dt.month.toString().padLeft(2, '0')}.'
          '${dt.year}';
    } catch (_) {
      return '';
    }
  }

  bool _shouldShowDateHeader(int index) {
    if (index == 0) return true;

    final current = DateTime.tryParse(messages[index]['created_at'] ?? '');
    final previous = DateTime.tryParse(messages[index - 1]['created_at'] ?? '');

    if (current == null || previous == null) return false;

    return current.year != previous.year ||
        current.month != previous.month ||
        current.day != previous.day;
  }

  bool _isMine(dynamic message) {
    return message['is_from_admin'] != true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : errorText != null
                  ? _errorState()
                  : RefreshIndicator(
                      onRefresh: fetchMessages,
                      child: messages.isEmpty
                          ? LayoutBuilder(
                              builder: (context, constraints) {
                                return SingleChildScrollView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: constraints.maxHeight,
                                    ),
                                    child: const Center(
                                      child: Text(
                                        'Поки що немає повідомлень',
                                        style: TextStyle(
                                          fontSize: 15,
                                          color: textMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            )
                          : LayoutBuilder(
                              builder: (context, constraints) {
                                return SingleChildScrollView(
                                  controller: scrollController,
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: constraints.maxHeight,
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: List.generate(messages.length, (
                                        index,
                                      ) {
                                        final message = messages[index];

                                        return Column(
                                          children: [
                                            if (_shouldShowDateHeader(index))
                                              _dateHeader(
                                                _formatDateHeader(
                                                  message['created_at'],
                                                ),
                                              ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                              child: _messageBubble(
                                                text: message['text'] ?? '',
                                                imageUrl: message['image_url'],
                                                isMine: _isMine(message),
                                                time: _formatTime(
                                                  message['created_at'],
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      }),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
            ),
            _inputArea(),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 18),
      color: pageBg,
      child: const Center(
        child: Text(
          'Чат з притулком',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: textDark,
          ),
        ),
      ),
    );
  }

  Widget _dateHeader(String text) {
    if (text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: cardWhite,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black12),
          ),
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              color: textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _messageBubble({
    required String text,
    required String? imageUrl,
    required bool isMine,
    required String time,
  }) {
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 290),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isMine ? accentBlue : cardWhite,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMine ? 18 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 18),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x10000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (imageUrl != null && imageUrl.toString().isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            FullscreenImageScreen(imageUrl: imageUrl),
                      ),
                    );
                  },
                  child: Image.network(
                    imageUrl,
                    width: 250,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return const Text("Не вдалося завантажити фото");
                    },
                  ),
                ),
              ),
              if (text.isNotEmpty) const SizedBox(height: 8),
            ],
            if (text.isNotEmpty)
              Text(
                text,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.35,
                  color: isMine ? Colors.white : textDark,
                ),
              ),
            if (time.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                time,
                style: TextStyle(
                  fontSize: 11,
                  color: isMine ? Colors.white70 : textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _inputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      color: pageBg,
      child: Column(
        children: [
          if (selectedImage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.file(
                      File(selectedImage!.path),
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: GestureDetector(
                      onTap: () {
                        setState(() => selectedImage = null);
                      },
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(6),
                        child: const Icon(Icons.close, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: cardWhite,
              borderRadius: BorderRadius.circular(30),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.photo, color: accentBlue),
                  onPressed: isSending ? null : showImagePickerOptions,
                ),
                Expanded(
                  child: TextField(
                    controller: messageController,
                    minLines: 1,
                    maxLines: 4,
                    style: const TextStyle(color: textDark),
                    decoration: const InputDecoration(
                      hintText: 'Написати повідомлення...',
                      hintStyle: TextStyle(color: textMuted),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: isSending ? null : sendMessage,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isSending ? Colors.grey : accentBlue,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Icon(
                      isSending ? Icons.hourglass_empty : Icons.send,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 36),
            const SizedBox(height: 10),
            Text(
              errorText ?? 'Сталася помилка',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: textDark),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: fetchMessages,
              style: ElevatedButton.styleFrom(
                backgroundColor: accentBlue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Спробувати ще раз'),
            ),
          ],
        ),
      ),
    );
  }
}

class FullscreenImageScreen extends StatelessWidget {
  final String imageUrl;

  const FullscreenImageScreen({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(child: InteractiveViewer(child: Image.network(imageUrl))),
          Positioned(
            top: 40,
            right: 16,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}
