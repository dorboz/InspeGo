// lib/screens/home/tabs/meeting/video_tile.dart
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as rtc;
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:inspego/Core/app_colors.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/widgets/shared_widgets.dart';

class VideoTile extends StatefulWidget {
  final String id;
  final String name;
  final rtc.MediaStream? stream;
  final bool isSelf;

  const VideoTile({
    super.key,
    required this.id,
    required this.name,
    required this.stream,
    this.isSelf = false,
  });

  @override
  State<VideoTile> createState() => _VideoTileState();
}

class _VideoTileState extends State<VideoTile> {
  final _renderer = rtc.RTCVideoRenderer();
  bool _isRendererInitialized = false;

  @override
  void initState() {
    super.initState();
    _initRenderer();
  }

  Future<void> _initRenderer() async {
    try {
      await _renderer.initialize();
      if (mounted) {
        setState(() {
          _isRendererInitialized = true;
        });
        if (widget.stream != null) {
          _renderer.srcObject = widget.stream;
        }
      }
    } catch (e) {
      debugPrint('Error initializing renderer: $e');
    }
  }

  @override
  void didUpdateWidget(VideoTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stream != oldWidget.stream && _isRendererInitialized) {
      _renderer.srcObject = widget.stream;
    }
  }

  @override
  void dispose() {
    if (_isRendererInitialized) {
      _renderer.srcObject = null;
      _renderer.dispose();
      _isRendererInitialized = false;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Get.find<ThemeController>();
    final languageProvider = Get.find<LanguageProvider>();
    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final cardColor = cs.surface;
    final textPrimary = cs.onSurface;
    final isDark = Get.isDarkMode;
    final hasVideo = _isRendererInitialized && _renderer.textureId != null && widget.stream != null;

    if (!_isRendererInitialized || widget.stream == null) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.accentColor),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: cardColor.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: visibleBorderColor(cs, isDark)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasVideo)
            rtc.RTCVideoView(
              _renderer,
              objectFit: rtc.RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              mirror: widget.isSelf,
            )
          else
            Container(
              decoration: BoxDecoration(
                color: cardColor.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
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
                        color: textPrimary,
                        fontSize: isPortrait ? 14 : 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            left: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.accentColor.withOpacity(0.7), AppColors.orange.withOpacity(0.7)]),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                widget.name,
                style: GoogleFonts.roboto(
                  color: textPrimary,
                  fontSize: isPortrait ? 14 : 12,
                  fontWeight: FontWeight.w600,
                ),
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
