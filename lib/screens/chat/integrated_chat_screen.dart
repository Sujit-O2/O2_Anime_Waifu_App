import 'package:flutter/material.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/services/ai/voice_response_service.dart';
import 'package:anime_waifu/services/ai/wake_word_service.dart';
import 'package:anime_waifu/services/ui/particle_effects_engine.dart';
import 'package:anime_waifu/widgets/chat/typing_indicator.dart';
import 'package:anime_waifu/widgets/chat/enhanced_chat_bubble.dart';
import 'package:provider/provider.dart';

class IntegratedChatScreen extends StatefulWidget {
  const IntegratedChatScreen({super.key});

  @override
  State<IntegratedChatScreen> createState() => _IntegratedChatScreenState();
}

class _IntegratedChatScreenState extends State<IntegratedChatScreen> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _controller = TextEditingController();
  bool _isTyping = false;
  final ScrollController _scrollController = ScrollController();
  late VoiceResponseService _voiceService;

  @override
  void initState() {
    super.initState();
    _initServices();
    _setupWakeWord();
  }

  void _initServices() async {
    _voiceService = VoiceResponseService();
    await _voiceService.initialize();
  }

  void _setupWakeWord() {
    WakeWordService().onDetected.listen((phrase) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Wake word detected: $phrase')),
        );
      }
    });
  }

  void _sendMessage() async {
    if (_controller.text.isEmpty) return;
    
    final message = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: 'user',
      content: _controller.text,
      timestamp: DateTime.now(),
    );
    
    setState(() {
      _messages.add(message);
      _isTyping = true;
    });
    _controller.clear();

    Future.delayed(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      final response = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: 'assistant',
        content: 'I heard you! How can I help you, my love?',
        timestamp: DateTime.now(),
      );
      
      setState(() {
        _messages.add(response);
        _isTyping = false;
      });

      _voiceService.speak(response.content, mood: 'happy');
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ParticleEngine(),
      child: Scaffold(
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                itemCount: _messages.length + 1,
                itemBuilder: (_, index) {
                  if (index == _messages.length) {
                    return _isTyping ? const TypingIndicator(sender: 'Zero Two') : const SizedBox.shrink();
                  }
                  return EnhancedChatBubble(
                    message: _messages[index],
                    isOutgoing: _messages[index].role == 'user',
                  );
                },
              ),
            ),
            _buildInput(),
          ],
        ),
      ),
    );
  }

  Widget _buildInput() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.attach_file), onPressed: () {}),
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Type a message...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ),
          IconButton(icon: const Icon(Icons.send), onPressed: _sendMessage),
        ],
      ),
    );
  }
}