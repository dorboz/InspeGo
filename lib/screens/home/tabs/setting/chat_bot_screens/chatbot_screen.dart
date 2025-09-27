import 'dart:convert';
import 'dart:developer' as dev;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen>
    with TickerProviderStateMixin {
  final _messages = <_Msg>[]; // pile (dernier en haut)
  final _input = TextEditingController();
  late final AnimationController _dots; // points “typing”
  bool _botTyping = false;

  @override
  void initState() {
    super.initState();
    _dots = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
    // message d’accueil
    _addBot("hello_chatbot".tr + "\n" + "i_am_inspego_assistant".tr + "\n"
        + "ask_me_a_question".tr);
  }

  @override
  void dispose() {
    _input.dispose();
    _dots.dispose();
    super.dispose();
  }

  void _addUser(String t) =>
      setState(() => _messages.insert(0, _Msg.user(t)));
  void _addBot(String t) =>
      setState(() => _messages.insert(0, _Msg.bot(t)));

  Future<String> _callApi(String prompt) async {
    try {
      final uri = Uri.parse('https://voicetovoice.virtalya.com/api/chat');
      final res = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'text': prompt}),
      );
      dev.log('Chat API → ${res.statusCode}: ${res.body}');
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        // essaie plusieurs clés possibles
        return data['response']?.toString() ??
            data['message']?.toString() ??
            data['answer']?.toString() ??
            'sorry_no_response'.tr;
      } else {
        return 'server_error'.tr;
      }
    } catch (e) {
      return 'cannot_connect_to_server'.tr;
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _botTyping) return;

    _addUser(text);
    _input.clear();

    // indicateur typing
    setState(() {
      _botTyping = true;
      _messages.insert(0, _Msg.bot('__typing__'));
    });

    final reply = await _callApi(text);

    if (!mounted) return;
    setState(() {
      // enlever typing
      final i = _messages.indexWhere((m) => m.isTyping);
      if (i >= 0) _messages.removeAt(i);
      _botTyping = false;
      _addBot(reply);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          IconButton(
                            icon: Icon(
                              Get.locale?.languageCode == 'ar' ? Icons.arrow_forward : Icons.arrow_back,
                              color: cs.onSurface,
                            ),
                            onPressed: () => Get.back(),
                          ),
                          const BrandLogo(size: 48, padding: 8),
                          const SizedBox(width: 16),
                          Expanded(
                            child: NeonTitle(
                              text: 'assistant'.tr,
                              colors: [cs.primary, cs.secondary],
                              textAlign: Get.locale?.languageCode == 'ar' ? TextAlign.right : TextAlign.left,
                              style: tt.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                fontSize: 28,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              // Chat Content
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: GlassCard(
                      tint: cs.primary.withOpacity(0.1),
                      child: Column(
                        children: [
                          // liste messages
                          Expanded(
                            child: ListView.builder(
                              reverse: true,
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                              itemCount: _messages.length,
                              itemBuilder: (_, i) {
                                final m = _messages[i];
                                if (m.isTyping) return _TypingBubble(controller: _dots);
                                final isUser = m.isUser;
                                final bubbleColor = isUser
                                    ? cs.secondary.withOpacity(0.16)
                                    : cs.primary.withOpacity(0.14);
                                final border = isUser
                                    ? cs.secondary.withOpacity(0.45)
                                    : cs.primary.withOpacity(0.45);

                                return Align(
                                  alignment:
                                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                                  child: Container(
                                    constraints:
                                        BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                                    margin: const EdgeInsets.symmetric(vertical: 6),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: bubbleColor,
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(16),
                                        topRight: const Radius.circular(16),
                                        bottomLeft:
                                            Radius.circular(isUser ? 16 : 6),
                                        bottomRight:
                                            Radius.circular(isUser ? 6 : 16),
                                      ),
                                      border: Border.all(color: border),
                                      boxShadow: [
                                        BoxShadow(
                                          color: bubbleColor.withOpacity(0.25),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        )
                                      ],
                                    ),
                                    child: SelectableText(
                                      m.text,
                                      style: TextStyle(
                                        height: 1.35,
                                        color: cs.onBackground,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),

                          // composer
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(24),
                                      border:
                                          Border.all(color: cs.primary.withOpacity(0.45)),
                                    ),
                                    child: TextField(
                                      controller: _input,
                                      minLines: 1,
                                      maxLines: 4,
                                      decoration: InputDecoration(
                                        hintText: 'ask_a_question'.tr,
                                        border: InputBorder.none,
                                        contentPadding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 12),
                                      ),
                                      onSubmitted: (_) => _send(),
                                      textDirection:
                                          Get.locale?.languageCode == 'ar'
                                              ? TextDirection.rtl
                                              : TextDirection.ltr,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                FilledButton.icon(
                                  onPressed: _send,
                                  icon: const Icon(Icons.send_rounded, size: 18),
                                  label: Text('send'.tr, style: tt.labelLarge),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  final AnimationController controller;
  const _TypingBubble({required this.controller});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: cs.primary.withOpacity(0.12),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(6),
            bottomRight: Radius.circular(16),
          ),
          border: Border.all(color: cs.primary.withOpacity(0.35)),
        ),
        child: AnimatedBuilder(
          animation: controller,
          builder: (_, __) {
            final step = ((controller.value * 4).floor() % 4);
            final dots = '.' * step;
            return Text('bot_typing'.tr + dots,
                style: TextStyle(color: cs.onBackground.withOpacity(0.9)));
          },
        ),
      ),
    );
  }
}

class _Msg {
  final String text;
  final bool isUser;
  final bool isTyping;
  _Msg._(this.text, this.isUser, this.isTyping);

  factory _Msg.user(String t) => _Msg._(t, true, false);
  factory _Msg.bot(String t) =>
      _Msg._(t, false, t == '__typing__'); // typing sentinel
}