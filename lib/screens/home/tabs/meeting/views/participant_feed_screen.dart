// lib/screens/home/tabs/meeting/participant_feed_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:inspego/Core/app_colors.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/screens/home/tabs/meeting/service/socket_service.dart';
import 'package:inspego/widgets/shared_widgets.dart';
import 'package:inspego/widgets/animated_background.dart';

class ParticipantFeedScreen extends StatefulWidget {
  final String roomId;
  final String participantId;

  const ParticipantFeedScreen({
    super.key,
    required this.roomId,
    required this.participantId,
  });

  @override
  State<ParticipantFeedScreen> createState() => _ParticipantFeedScreenState();
}

class _ParticipantFeedScreenState extends State<ParticipantFeedScreen> {
  late final SocketService _sock;
  rtc.RTCPeerConnection? _pc;
  final _renderer = rtc.RTCVideoRenderer();
  bool _isRendererInitialized = false;

  @override
  void initState() {
    super.initState();
    _initRendererAndSocket();
  }

  Future<void> _initRendererAndSocket() async {
    try {
      await _renderer.initialize();
      if (mounted) {
        setState(() {
          _isRendererInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('Error initializing renderer: $e');
      return;
    }

    _sock = SocketService(baseUrl: 'https://conference.virtalya.com');
    _sock.connectAndJoin(
      widget.roomId,
      'FeedViewer',
      onApproved: () => _sock.enterRoom(widget.roomId, 'FeedViewer'),
      onExistingUsers: (users) {
        if (users.any((u) => u['id'] == widget.participantId)) {
          _setupPeer();
        }
      },
    );

    _sock.onOffer = _handleOffer;
    _sock.onAnswer = _handleAnswer;
    _sock.onIce = _handleIce;
  }

  Future<void> _setupPeer() async {
    if (_pc != null) return;

    try {
      _pc = await rtc.createPeerConnection({
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'},
          {'urls': 'stun:stun1.l.google.com:19302'},
          {'urls': 'stun:stun2.l.google.com:19302'},
        ],
        'sdpSemantics': 'unified-plan',
      });

      _pc!.onIceCandidate = (c) {
        if (c != null) {
          _sock.emitIce(widget.participantId, c.toMap());
          debugPrint('Sent ICE candidate for peer ${widget.participantId}');
        }
      };

      _pc!.onTrack = (event) {
        if (event.track.kind == 'video' && _isRendererInitialized) {
          _renderer.srcObject = event.streams[0];
          if (mounted) {
            setState(() {});
          }
          debugPrint('Received video track for peer ${widget.participantId}');
        }
      };

      _pc!.onConnectionState = (state) {
        debugPrint('Peer connection state: $state for peer ${widget.participantId}');
        if (state == rtc.RTCPeerConnectionState.RTCPeerConnectionStateFailed) {
          _pc!.restartIce();
          debugPrint('Restarting ICE for peer ${widget.participantId}');
        }
      };

      final offer = await _pc!.createOffer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': true,
      });
      await _pc!.setLocalDescription(offer);
      _sock.emitOffer(widget.participantId, offer.toMap());
      debugPrint('Offer sent to peer ${widget.participantId}');
    } catch (e) {
      debugPrint('Error setting up peer connection: $e');
    }
  }

  Future<void> _handleOffer(String from, Map sdp) async {
    if (from != widget.participantId) return;
    await _setupPeer();
    try {
      await _pc!.setRemoteDescription(
        rtc.RTCSessionDescription(sdp['sdp'], sdp['type']),
      );
      final answer = await _pc!.createAnswer({
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': true,
      });
      await _pc!.setLocalDescription(answer);
      _sock.emitAnswer(from, answer.toMap());
      debugPrint('Answer sent to peer $from');
    } catch (e) {
      debugPrint('Error handling offer from $from: $e');
    }
  }

  Future<void> _handleAnswer(String from, Map sdp) async {
    if (from != widget.participantId) return;
    try {
      await _pc?.setRemoteDescription(
        rtc.RTCSessionDescription(sdp['sdp'], sdp['type']),
      );
      debugPrint('Answer received and set for peer $from');
    } catch (e) {
      debugPrint('Error handling answer from $from: $e');
    }
  }

  Future<void> _handleIce(String from, Map ice) async {
    if (from != widget.participantId) return;
    try {
      await _pc?.addCandidate(
        rtc.RTCIceCandidate(
          ice['candidate'],
          ice['sdpMid'],
          ice['sdpMLineIndex'],
        ),
      );
      debugPrint('ICE candidate added for peer $from');
    } catch (e) {
      debugPrint('Error handling ICE from $from: $e');
    }
  }

  @override
  void dispose() {
    if (_isRendererInitialized) {
      _renderer.srcObject = null;
      _renderer.dispose();
      _isRendererInitialized = false;
    }
    _pc?.close();
    _pc = null;
    _sock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Get.find<ThemeController>();
    final languageProvider = Get.find<LanguageProvider>();
    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final primaryColor = cs.primary;
    final textPrimary = cs.onSurface;
    final textSecondary = cs.onSurfaceVariant;
    final isDark = Get.isDarkMode;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: NeonTitle(
          text: '${'feed'.tr} ${widget.participantId}',
          colors: [AppColors.accentColor, AppColors.orange],
          style: GoogleFonts.bebasNeue(
            fontSize: isPortrait ? 24 : 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.accentColor),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: isPortrait ? 8 : 12),
            child: GlassPillEmoji(
              emoji: languageProvider.getCurrentLanguageEmoji(),
              tooltip: languageProvider.getCurrentLanguageName(),
              bg: cs.surface.withOpacity(0.5),
              border: visibleBorderColor(cs, isDark),
              textColor: cs.onSurface,
            ),
          ),
          IconButton(
            icon: Icon(
              themeProvider.mode.value == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode,
              color: AppColors.accentColor,
            ),
            onPressed: () => themeProvider.toggle(),
          ),
        ],
      ),
      body: AnimatedGradientBackground(
        child: Center(
          child: _isRendererInitialized && _renderer.textureId != null
              ? Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: visibleBorderColor(cs, isDark)),
                  ),
                  child: rtc.RTCVideoView(_renderer, mirror: true),
                )
              : Container(
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.videocam_off,
                        size: 40,
                        color: AppColors.accentColor,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'no_video'.tr,
                        style: GoogleFonts.roboto(
                          color: textSecondary,
                          fontSize: isPortrait ? 16 : 14,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Color visibleBorderColor(ColorScheme cs, bool isDark) {
    return isDark ? cs.primary.withOpacity(0.3) : cs.primary.withOpacity(0.2);
  }
}
