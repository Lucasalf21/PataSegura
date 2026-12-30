import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class LlmTestScreen extends StatefulWidget {
  const LlmTestScreen({super.key});

  @override
  State<LlmTestScreen> createState() => _LlmTestScreenState();
}

class _LlmTestScreenState extends State<LlmTestScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<String> _messages = [];
  bool _isInitializing = true;
  bool _isGenerating = false;

  // Gemini Cloud State
  late final ChatSession _chat;

  @override
  void initState() {
    super.initState();
    _initModels();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _initModels() async {
    try {
      // Initialize Gemini Cloud
      final geminiModel = GenerativeModel(
        model: 'gemini-flash-latest',
        apiKey: dotenv.get('GEMINI_API_KEY'),
      );
      _chat = geminiModel.startChat();

      if (mounted) {
        setState(() {
          _isInitializing = false;
          _messages.add('System Ready! Gemini Cloud model loaded.');
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _messages.add('Initialization Error: $e');
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add('You: $text');
      _isGenerating = true;
    });
    _controller.clear();

    try {
      // Gemini Cloud Logic
      final response = await _chat.sendMessage(Content.text(text));
      setState(() {
        _messages.add('Gemini: ${response.text}');
      });
    } catch (e) {
      setState(() {
        _messages.add('Error: $e');
      });
    } finally {
      setState(() {
        _isGenerating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gemini Assistant'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg.startsWith('You:');
                
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser ? Colors.blue[50] : Colors.green[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isUser ? Colors.blue[200]! : Colors.green[200]!,
                    ),
                  ),
                  child: Text(msg),
                );
              },
            ),
          ),
          if (_isGenerating)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: LinearProgressIndicator(),
            ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Ask Gemini...',
                      border: OutlineInputBorder(),
                    ),
                    enabled: !_isInitializing && !_isGenerating,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: (_isInitializing || _isGenerating)
                      ? null
                      : _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}