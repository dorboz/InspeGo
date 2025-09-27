import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:inspego/Core/app_colors.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/screens/home/tabs/meeting/controllers/chat_pane.dart';
import 'package:inspego/screens/home/tabs/meeting/controllers/webrtc_controller.dart';
import 'package:inspego/screens/home/tabs/meeting/views/join_screen.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:inspego/widgets/shared_widgets.dart';

import 'package:inspego/widgets/animated_background.dart';
import '../service/socket_service.dart';
import 'video_tile.dart';

class RoomScreen extends StatefulWidget {
  final String roomId;
  final String displayName;

  const RoomScreen({
    super.key,
    required this.roomId,
    required this.displayName,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen>
    with SingleTickerProviderStateMixin {
  late WebRTCController _rtc;
  late SocketService _sock;
  bool _isOwner = false;
  String? _focusedId;
  dynamic _focusedParticipant;

  @override
  void initState() {
    super.initState();

    // Initialize controllers only if not already registered
    if (!Get.isRegistered<ChatPaneController>()) {
      Get.put(ChatPaneController());
    }

    _rtc = Get.isRegistered<WebRTCController>()
        ? Get.find<WebRTCController>()
        : WebRTCController(
            baseUrl: 'https://conference.virtalya.com',
            roomId: widget.roomId,
            displayName: widget.displayName,
          );
    if (!Get.isRegistered<WebRTCController>()) {
      Get.put(_rtc);
      _rtc.onInit();
    }

    _sock = Get.isRegistered<SocketService>(tag: 'socket_service')
        ? Get.find<SocketService>(tag: 'socket_service')
        : SocketService(baseUrl: 'https://conference.virtalya.com');
    if (!Get.isRegistered<SocketService>(tag: 'socket_service')) {
      Get.put<SocketService>(_sock, tag: 'socket_service');
    }

    _initializeSocket();
  }

  void _initializeSocket() {
    _sock.connectAndJoin(
      widget.roomId,
      widget.displayName,
      onApproved: () {
        _isOwner = false;
        _sock.enterRoom(widget.roomId, widget.displayName);
        _rtc.attachSocket(_sock);
        debugPrint('[RoomScreen] Socket approved & attached'); // Log إضافي
      },
      onPendingRequest: (id, name) {
        setState(() => _isOwner = true);
        _showPendingDialog(id, name);
      },
      onExistingUsers: (users) {
        if (users.isEmpty) {
          setState(() => _isOwner = true);
        }
        for (final u in users) {
          _rtc.addPeer(u['id'], u['name']);
        }
        _rtc.participants.refresh();
        debugPrint('[RoomScreen] Existing users loaded: ${users.length}'); // Log
      },
      onUserConnected: (id, name) {
        _rtc.addPeer(id, name);
        if (mounted) setState(() {});
        debugPrint('[RoomScreen] User connected: $name ($id)'); // Log
      },
      onUserDisconnected: _rtc.removePeer,
      onChatHistory: (history) {
        ChatPaneController.to.setHistory(history);
      },
      onChat: (p) {
        if (p['id'] == _rtc.selfId) return;
        final message = {
          'name': p['name'],
          'msg': p['msg'],
          'mine': false,
          'ts': p['ts'] ?? DateTime.now().millisecondsSinceEpoch,
        };
        ChatPaneController.to.addMessage(message);
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cameraStatus = await Permission.camera.request();
      final micStatus = await Permission.microphone.request();
      print('[RoomScreen] Post-init permissions: Camera=$cameraStatus, Mic=$micStatus'); // إضافة هذا اللوج للـ debug

      if (!cameraStatus.isGranted || !micStatus.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('permissions_required'.tr)),
          );
        }
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const JoinScreen()),
          );
        }
        return;
      }
      debugPrint('[RoomScreen] Permissions granted: Camera=$cameraStatus, Mic=$micStatus'); // Log
    });
  }

  void _showPendingDialog(String id, String name) {
    final languageProvider = Get.find<LanguageProvider>();
    final themeProvider = Get.find<ThemeController>();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final cardColor = Get.isDarkMode ? AppColors.cardDark : AppColors.cardLight;
    final isDark = Get.isDarkMode;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: cardColor.withOpacity(0.7),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: visibleBorderColor(cs, isDark)),
        ),
        title: NeonTitle(
          text: 'connection_request'.tr,
          colors: [AppColors.accentColor, AppColors.orange],
          style: GoogleFonts.bebasNeue(fontSize: 18),
        ),
        content: Text(
          '$name ${'wishes_to_join'.tr}',
          style: GoogleFonts.roboto(
            color: Get.isDarkMode
                ? AppColors.textPrimaryDark
                : AppColors.textPrimaryLight,
            fontSize: 16,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _sock.approveUser(widget.roomId, id, false);
              Navigator.pop(context);
            },
            child: Text(
              'deny'.tr,
              style: GoogleFonts.roboto(
                color: AppColors.accentColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              _sock.approveUser(widget.roomId, id, true);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentColor,
              foregroundColor: Get.isDarkMode
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'accept'.tr,
              style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _leaveRoom() async {
    try {
      _rtc.leave();
      _sock.dispose();
      Get.delete<ChatPaneController>();
      Get.delete<SocketService>(tag: 'socket_service');
      Get.delete<WebRTCController>();

      // Navigate to JoinScreen
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const JoinScreen()),
        (Route<dynamic> route) => false,
      );
    } catch (e) {
      debugPrint('Error in _leaveRoom: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error leaving room: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    // Do not dispose controllers to allow rejoining
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Get.find<ThemeController>();
    final languageProvider = Get.find<LanguageProvider>();
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final primaryColor = cs.primary;
    final secondaryColor = cs.secondary;
    final cardColor = cs.surface;
    final isDark = Get.isDarkMode;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  expandedHeight: isPortrait ? 140.0 : 120.0,
                  floating: true,
                  pinned: true,
                  backgroundColor: primaryColor,
                  elevation: 4,
                  shadowColor: const Color.fromARGB(255, 11, 11, 11).withOpacity(0.3),
                  leading: const SizedBox.shrink(), // <-- فلèche supprimée
                  title: NeonTitle(
                    text: '${'room'.tr} ${widget.roomId}',
                    colors: [AppColors.accentColor, AppColors.orange],
                    style: GoogleFonts.bebasNeue(
                      fontSize: isPortrait ? 24 : 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  centerTitle: false,
                  actions: [
                    IconButton(
                      icon: Icon(
                        themeProvider.mode.value == ThemeMode.dark
                            ? Icons.light_mode
                            : Icons.dark_mode,
                        color: AppColors.accentColor,
                      ),
                      onPressed: () => themeProvider.toggle(),
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    collapseMode: CollapseMode.pin,
                    background: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? AppColors.darkStops
                              : AppColors.lightStops,
                        ),
                      ),
                    ),
                  ),
                ),
              ];
            },
            body: Obx(
              () {
                // ابحث عن self participant
                final selfParticipant = _rtc.participants.firstWhereOrNull((p) => p.id == 'self');
                debugPrint('[RoomScreen] Participants count: ${_rtc.participants.length}, Self exists: ${selfParticipant != null}'); // Log للـ debug

                return Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          // الـ Grid للـ remote participants (مش skip self هنا، لكن self هيكون صغير في PIP)
                          _focusedId == null
                              ? GridView.builder(
                                  padding: EdgeInsets.all(isPortrait ? 12 : 16),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        mainAxisSpacing: 8,
                                        crossAxisSpacing: 8,
                                      ),
                                  itemCount: _rtc.participants.length,
                                  itemBuilder: (_, i) {
                                    final p = _rtc.participants[i];
                                    // Skip self هنا عشان ما يظهرش في الـ grid الكبير
                                    if (p.id == 'self') return const SizedBox.shrink();
                                    return GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _focusedId = p.id;
                                          _focusedParticipant = p;
                                        });
                                      },
                                      child: VideoTile(
                                        id: p.id,
                                        name: p.displayName,
                                        stream: p.stream,
                                        isSelf: false,
                                      ),
                                    );
                                  },
                                )
                              : GestureDetector(
                                  onTap: () => setState(() {
                                    _focusedId = null;
                                    _focusedParticipant = null;
                                  }),
                                  child: VideoTile(
                                    id: _focusedId!,
                                    name: _focusedParticipant.displayName,
                                    stream: _focusedParticipant.stream,
                                    isSelf: _focusedId == 'self', // صحح هنا للـ self
                                  ),
                                ),
                          // ✅ إضافة Self-View (PIP) في الزاوية اليمين تحت – هذا الحل الرئيسي!
                          if (selfParticipant != null && selfParticipant.stream != null)
                            Positioned(
                              bottom: 16,
                              right: 16,
                              width: 100, // صغير عشان ما يغطيش
                              height: 150,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.accentColor, width: 2),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: VideoTile(
                                    id: 'self',
                                    name: widget.displayName,
                                    stream: selfParticipant.stream,
                                    isSelf: true, // Mirror للـ self
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      height: isPortrait ? 300 : 400,
                      padding: EdgeInsets.all(isPortrait ? 12 : 16),
                      child: const ChatPane(),
                    ),
                    _buildControls(
                      context,
                      themeProvider,
                      languageProvider,
                      isPortrait,
                      cardColor,
                      cs,
                      isDark,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControls(
    BuildContext context,
    ThemeController themeProvider,
    LanguageProvider languageProvider,
    bool isPortrait,
    Color cardColor,
    ColorScheme cs,
    bool isDark,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8,
        vertical: isPortrait ? 8 : 12,
      ),
      decoration: BoxDecoration(
        color: cardColor.withOpacity(0.7),
        border: Border(
          top: BorderSide(color: visibleBorderColor(cs, isDark), width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_isOwner)
            Tooltip(
              message: 'room_owner'.tr,
              child: Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Row(
                  children: [
                    const Icon(
                      Icons.star,
                      size: 20,
                      color: AppColors.accentColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Owner',
                      style: TextStyle(
                        color: AppColors.accentColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const Spacer(),
          Obx(
            () => Material(
              color: cardColor.withOpacity(0.7),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: visibleBorderColor(cs, isDark)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _rtc.toggleMic,
                splashColor: AppColors.secondaryDark.withOpacity(0.2),
                highlightColor: AppColors.secondaryDark.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    _rtc.micOn.value ? Icons.mic : Icons.mic_off,
                    color: AppColors.accentColor,
                    size: isPortrait ? 28 : 24,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Obx(
            () => Material(
              color: cardColor.withOpacity(0.7),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: visibleBorderColor(cs, isDark)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _rtc.cycleCamera,
                splashColor: AppColors.secondaryDark.withOpacity(0.2),
                highlightColor: AppColors.secondaryDark.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    _rtc.camState.value == 0
                        ? Icons.videocam_off
                        : Icons.videocam,
                    color: AppColors.accentColor,
                    size: isPortrait ? 28 : 24,
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: _leaveRoom,
            icon: const Icon(Icons.exit_to_app, color: Colors.red, size: 20),
            label: Text(
              'leave'.tr,
              style: GoogleFonts.roboto(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                fontSize: isPortrait ? 14 : 12,
              ),
            ),
            style: TextButton.styleFrom(
              backgroundColor: Colors.red.withOpacity(0.1),
              padding: EdgeInsets.symmetric(
                horizontal: isPortrait ? 12 : 8,
                vertical: isPortrait ? 8 : 6,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color visibleBorderColor(ColorScheme cs, bool isDark) {
    return isDark ? cs.primary.withOpacity(0.3) : cs.primary.withOpacity(0.2);
  }
}
