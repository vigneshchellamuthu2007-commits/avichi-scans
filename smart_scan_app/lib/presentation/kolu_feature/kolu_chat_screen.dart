import 'package:flutter/material.dart';
import 'package:smart_scan_app/core/theme/kolu_theme.dart';
import 'package:smart_scan_app/features/kolu/models/kolu_character.dart';
import 'package:smart_scan_app/features/kolu/services/kolu_chat_service.dart';
import 'package:smart_scan_app/presentation/kolu_feature/widgets/language_toggle_button.dart';

class KoluChatScreen extends StatefulWidget {
  final KoluCharacter? initialCharacter;
  final String currentLang;

  const KoluChatScreen({
    super.key,
    this.initialCharacter,
    this.currentLang = 'ta',
  });

  @override
  State<KoluChatScreen> createState() => _KoluChatScreenState();
}

class _KoluChatScreenState extends State<KoluChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final KoluChatService _chatService = KoluChatService();
  final List<KoluChatMessage> _messages = [];
  bool _isTyping = false;
  late String _lang;

  @override
  void initState() {
    super.initState();
    _lang = widget.currentLang;

    // Welcome greeting
    final welcomeMsg = _lang == 'ta'
        ? 'வணக்கம்! நான் கொலு AI. கொலு பொம்மைகள் மற்றும் பாரம்பரியக் கதைகள் குறித்து எதையும் கேளுங்கள்.'
        : 'Welcome! I am Kolu AI. Ask me anything about Kolu characters, stories, and cultural heritage.';

    _messages.add(KoluChatMessage(text: welcomeMsg, isUser: false));
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  List<String> _getQuickPrompts() {
    final isTa = _lang == 'ta';
    if (widget.initialCharacter != null) {
      final c = widget.initialCharacter!;
      return isTa
          ? [
              '${c.nameTamil} யார்?',
              'அவருடைய முக்கியத்துவம் என்ன?',
              'கொலுவில் இதன் பங்கு என்ன?',
              'கதையைத் தமிழில் சொல்லுங்கள்.'
            ]
          : [
              'Who is ${c.nameEnglish}?',
              'What is the cultural importance?',
              'Why is this character in Kolu?',
              'Tell me the story.'
            ];
    }

    return isTa
        ? [
            'இந்த கடவுள் யார்?',
            'அவருடைய முக்கியத்துவம் என்ன?',
            'கொலுவில் இதன் பங்கு என்ன?',
            'கதை என்ன?'
          ]
        : [
            'Who is this character?',
            'What is the importance?',
            'Why is this used in Kolu?',
            'What is the story?'
          ];
  }

  Future<void> _sendMessage([String? customText]) async {
    final text = customText ?? _inputController.text.trim();
    if (text.isEmpty) return;

    _inputController.clear();

    setState(() {
      _messages.add(KoluChatMessage(text: text, isUser: true));
      _isTyping = true;
    });

    final response = await _chatService.askKoluAi(
      question: text,
      lang: _lang,
      currentCharacter: widget.initialCharacter,
    );

    if (mounted) {
      setState(() {
        _isTyping = false;
        _messages.add(KoluChatMessage(text: response, isUser: false));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTamil = _lang == 'ta';

    return Scaffold(
      backgroundColor: KoluTheme.creamBg,
      appBar: AppBar(
        backgroundColor: KoluTheme.maroonPrimary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            const Text('💬 '),
            Text(
              isTamil ? 'கொலு AI-யிடம் கேளுங்கள்' : 'Ask Kolu AI',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: LanguageToggleButton(
              currentLang: _lang,
              onLanguageChanged: (l) => setState(() => _lang = l),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── QUICK SUGGESTION PROMPTS ────────────────────────────────────
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(vertical: 6),
            color: KoluTheme.goldLight.withOpacity(0.4),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: _getQuickPrompts().map((p) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ActionChip(
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: KoluTheme.goldAccent),
                    label: Text(
                      p,
                      style: const TextStyle(fontSize: 12, color: KoluTheme.maroonPrimary),
                    ),
                    onPressed: () => _sendMessage(p),
                  ),
                );
              }).toList(),
            ),
          ),

          // ── CHAT MESSAGES LIST ──────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              itemCount: _messages.length,
              itemBuilder: (ctx, i) {
                final msg = _messages[i];
                return _buildMessageBubble(msg);
              },
            ),
          ),

          if (_isTyping)
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: KoluTheme.maroonPrimary),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isTamil ? 'கொலு AI பதிலளிக்கிறது...' : 'Kolu AI is answering...',
                    style: const TextStyle(fontSize: 12, color: KoluTheme.textMuted),
                  ),
                ],
              ),
            ),

          // ── INPUT BAR ──────────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: isTamil ? 'உங்கள் கேள்வியைக் கேளுங்கள்...' : 'Ask your question...',
                      hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                      filled: true,
                      fillColor: KoluTheme.creamBg,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: KoluTheme.goldAccent),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(color: KoluTheme.goldAccent.withOpacity(0.5)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: KoluTheme.maroonPrimary,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                    onPressed: () => _sendMessage(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(KoluChatMessage msg) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: msg.isUser ? KoluTheme.maroonPrimary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(msg.isUser ? 18 : 4),
            bottomRight: Radius.circular(msg.isUser ? 4 : 18),
          ),
          border: msg.isUser ? null : Border.all(color: KoluTheme.goldAccent.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            color: msg.isUser ? Colors.white : KoluTheme.textDark,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
