import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:inspego/Core/app_colors.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import '../service/socket_service.dart';

class ChatPaneController extends GetxController {
  static ChatPaneController get to => Get.find();

  final messages = <Map<String, dynamic>>[].obs;

  void addMessage(Map<String, dynamic> msg) {
    if (messages.isNotEmpty) {
      final last = messages.last;
      if (last['name'] == msg['name'] &&
          last['msg'] == msg['msg'] &&
          (msg['ts'] - (last['ts'] ?? 0)).abs() < 100) {
        return;
      }
    }
    messages.add(msg);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<ScrollController>(tag: 'chatScrollController')) {
        final scrollCtrl = Get.find<ScrollController>(tag: 'chatScrollController');
        scrollCtrl.animateTo(
          scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void setHistory(List hist) {
    messages.clear();
    messages.addAll(hist.cast<Map<String, dynamic>>());
    // Scroll to the bottom after setting history
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isRegistered<ScrollController>(tag: 'chatScrollController')) {
        final scrollCtrl = Get.find<ScrollController>(tag: 'chatScrollController');
        scrollCtrl.animateTo(
          scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
}

class ChatPane extends StatefulWidget {
  const ChatPane({super.key});

  @override
  State<ChatPane> createState() => _ChatPaneState();
}

class _ChatPaneState extends State<ChatPane> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late SocketService _socketService;

  @override
  void initState() {
    super.initState();
    // Register ScrollController with GetX for access in ChatPaneController
    Get.put(_scrollCtrl, tag: 'chatScrollController');
    // Initialize SocketService
    _socketService = Get.find<SocketService>(tag: 'socket_service');
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    Get.delete<ScrollController>(tag: 'chatScrollController');
    super.dispose();
  }

  void _sendMessage() {
    final message = _inputCtrl.text.trim();
    if (message.isEmpty) return;

    try {
      _socketService.sendMessage(
        _socketService.currentRoomId,
        _socketService.currentDisplayName,
        message,
      );
      ChatPaneController.to.addMessage({
        'name': _socketService.currentDisplayName,
        'msg': message,
        'mine': true,
        'ts': DateTime.now().millisecondsSinceEpoch,
      });
      _inputCtrl.clear();
    } catch (e) {
      final themeProvider = Get.find<ThemeController>();
      final isDark = themeProvider.mode.value == ThemeMode.dark;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'failed_send_message'.tr, // FIXED: Use .tr for GetX translation
              style: GoogleFonts.roboto(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              ),
            ),
            backgroundColor: AppColors.liveIndicator,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      }
      debugPrint('[ChatPane] Failed to send message: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Get.find<ThemeController>();
    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;
    final cs = Theme.of(context).colorScheme;
    final cardColor = themeProvider.mode.value == ThemeMode.dark ? AppColors.cardDark : AppColors.cardLight;
    final textPrimary = themeProvider.mode.value == ThemeMode.dark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
    final textSecondary = themeProvider.mode.value == ThemeMode.dark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
    final isDark = themeProvider.mode.value == ThemeMode.dark;

    return Container(
      decoration: BoxDecoration(
        color: cardColor.withOpacity(0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: visibleBorderColor(cs, isDark), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: Obx(
              () => ListView.builder(
                controller: _scrollCtrl,
                padding: EdgeInsets.all(isPortrait ? 12 : 16),
                itemCount: ChatPaneController.to.messages.length,
                itemBuilder: (context, index) {
                  final msg = ChatPaneController.to.messages[index];
                  final isMine = msg['mine'] == true;
                  return Align(
                    alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isMine
                              ? [AppColors.accentColor.withOpacity(0.8), AppColors.accentColor.withOpacity(0.6)]
                              : [textSecondary.withOpacity(0.2), textSecondary.withOpacity(0.1)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg['name'] ?? 'unknown'.tr, // FIXED: Use .tr for translation
                            style: GoogleFonts.roboto(
                              fontWeight: FontWeight.w600,
                              fontSize: isPortrait ? 12 : 10,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            msg['msg'] ?? '',
                            style: GoogleFonts.roboto(
                              fontSize: isPortrait ? 14 : 12,
                              color: textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatTimestamp(msg['ts']),
                            style: GoogleFonts.roboto(
                              fontSize: isPortrait ? 10 : 8,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isPortrait ? 12 : 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    decoration: InputDecoration(
                      hintText: 'type_message'.tr, // FIXED: Use .tr for GetX translation
                      hintStyle: GoogleFonts.roboto(
                        color: textSecondary,
                        fontSize: isPortrait ? 14 : 12,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: textSecondary.withOpacity(0.3)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(color: AppColors.accentColor),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: cardColor.withOpacity(0.5),
                    ),
                    style: GoogleFonts.roboto(
                      color: textPrimary,
                      fontSize: isPortrait ? 14 : 12,
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: cardColor.withOpacity(0.7),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: visibleBorderColor(cs, isDark)),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _sendMessage,
                    splashColor: AppColors.secondaryDark.withOpacity(0.2),
                    highlightColor: AppColors.secondaryDark.withOpacity(0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        Icons.send,
                        color: AppColors.accentColor,
                        size: isPortrait ? 24 : 20,
                      ),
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

  String _formatTimestamp(int? ts) {
    if (ts == null) return '';
    final date = DateTime.fromMillisecondsSinceEpoch(ts);
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

Color visibleBorderColor(ColorScheme cs, bool isDark) {
  return isDark ? cs.primary.withOpacity(0.3) : cs.primary.withOpacity(0.2);
}
