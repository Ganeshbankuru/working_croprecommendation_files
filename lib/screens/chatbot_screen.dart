import 'package:flutter/material.dart';
import '../utils/app_state.dart';
import '../theme/app_theme.dart';
import '../services/llm_service.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});
  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  bool _isTyping = false;

  final List<String> _quickChips = ['Crop Disease', 'Fertilizer Advice', 'Weather Info', 'Soil Health'];

  @override
  void initState() {
    super.initState();
    _messages.add({'text': 'Hello! I am your AI Farm Assistant. Ask me anything about your farm, crops, or soil.', 'isUser': false});
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    _controller.clear();

    setState(() {
      _messages.add({'text': text, 'isUser': true});
      _isTyping = true;
    });
    _scrollToBottom();

    // Send to LLM
    final response = await LlmService.instance.sendMessage(text);

    if (mounted) {
      setState(() {
        _messages.add({'text': response, 'isUser': false});
        _isTyping = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(_scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hc = AppState.instance.isHighContrast;
    return Column(children: [
      // Messages list
      Expanded(child: ListView.builder(
        controller: _scrollController, padding: const EdgeInsets.all(16),
        itemCount: _messages.length + (_isTyping ? 1 : 0),
        itemBuilder: (context, index) {
          // Typing indicator
          if (index == _messages.length && _isTyping) {
            return _buildTypingIndicator(hc);
          }
          final msg = _messages[index];
          return _buildMessage(text: msg['text'], isUser: msg['isUser'], hc: hc);
        },
      )),

      // Quick action chips
      SizedBox(height: 46, child: ListView(
        scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16),
        children: _quickChips.map((label) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ActionChip(label: Text(label, style: TextStyle(fontSize: 12, color: hc ? Colors.white : AppColors.soil)),
            backgroundColor: hc ? Colors.grey[900] : Colors.white,
            side: BorderSide(color: hc ? Colors.white24 : AppColors.creamDark),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            onPressed: () => _sendMessage(label)),
        )).toList(),
      )),

      // ======= TYPING BAR =======
      Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        decoration: BoxDecoration(
          color: hc ? Colors.grey[900] : Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 8, offset: const Offset(0, -2))]),
        child: SafeArea(top: false, child: Row(children: [
          Expanded(child: Container(
            decoration: BoxDecoration(
              color: hc ? Colors.grey[800] : AppColors.creamDark.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(24)),
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Type your question...',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              style: TextStyle(fontSize: 14, color: hc ? Colors.white : Colors.black87),
              textInputAction: TextInputAction.send,
              onSubmitted: _sendMessage,
            ),
          )),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AppColors.farmGreen, AppColors.farmGreenDark]),
              shape: BoxShape.circle),
            child: IconButton(
              icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
              onPressed: () => _sendMessage(_controller.text)),
          ),
        ])),
      ),
    ]);
  }

  Widget _buildTypingIndicator(bool hc) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CircleAvatar(backgroundColor: hc ? Colors.grey[800] : Colors.white, radius: 16,
        child: Icon(Icons.smart_toy, size: 20, color: hc ? Colors.white : Colors.grey[600])),
      const SizedBox(width: 8),
      Container(margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: hc ? Colors.black : Colors.white, borderRadius: BorderRadius.circular(16),
          border: hc ? Border.all(color: Colors.white24) : null),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.farmGreen)),
          const SizedBox(width: 10),
          Text('Thinking...', style: TextStyle(color: Colors.grey[500], fontSize: 13)),
        ])),
    ]);
  }

  Widget _buildMessage({required String text, required bool isUser, required bool hc}) {
    return Column(
      crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Row(mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (!isUser) ...[
            CircleAvatar(backgroundColor: hc ? Colors.grey[800] : Colors.white, radius: 16,
              child: Icon(Icons.smart_toy, size: 20, color: hc ? Colors.white : Colors.grey[600])),
            const SizedBox(width: 8),
          ],
          Flexible(child: Container(
            margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isUser ? (hc ? Colors.grey[800] : AppColors.farmGreen) : (hc ? Colors.black : Colors.white),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16), topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isUser ? 16 : 0), bottomRight: Radius.circular(isUser ? 0 : 16)),
              border: hc ? Border.all(color: Colors.white24) : null,
              boxShadow: [if (!isUser && !hc) BoxShadow(color: Colors.grey.withValues(alpha: 0.1), spreadRadius: 1, blurRadius: 2)]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (!isUser) ...[
                Text('AI Assistant', style: TextStyle(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
              ],
              Text(text, style: TextStyle(color: isUser ? Colors.white : (hc ? Colors.white : Colors.black87), fontSize: 14, height: 1.4)),
            ]),
          )),
        ]),
      ],
    );
  }
}
