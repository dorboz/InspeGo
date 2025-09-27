// lib/screens/home/tabs/meeting/views/join_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:permission_handler/permission_handler.dart';
import '../views/room_screen.dart';

class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final nameCtrl = TextEditingController();
  final roomCtrl = TextEditingController();
  bool loadingRoom = false;
  bool _isJoinHovered = false;
  bool _isCreateHovered = false;

  @override
  void dispose() {
    nameCtrl.dispose();
    roomCtrl.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    debugPrint('[JoinScreen] ► Create room (REST /api/random-id)…');
    setState(() => loadingRoom = true);
    try {
      final res = await http.get(
        Uri.parse('https://conference.virtalya.com/api/random-id'),
      );
      debugPrint('[JoinScreen] ↳ HTTP ${res.statusCode} ${res.body}');
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['id'] != null) {
        roomCtrl.text = data['id'];
      } else {
        throw Exception('Invalid response');
      }
    } catch (e, st) {
      debugPrint('[JoinScreen] ✖ create room error → $e\n$st');
      _showSnackBar(context, 'failed_create_room'.tr);
    } finally {
      if (mounted) {
        setState(() => loadingRoom = false);
      }
    }
  }

  Future<void> _join() async {
    final name = nameCtrl.text.trim();
    final room = roomCtrl.text.trim().isEmpty
        ? DateTime.now().millisecondsSinceEpoch.toRadixString(36)
        : roomCtrl.text.trim();

    if (name.isEmpty) {
      _showSnackBar(context, 'enter_name'.tr);
      return;
    }

    try {
      final cameraStatus = await Permission.camera.request();
      final micStatus = await Permission.microphone.request();

      if (cameraStatus.isGranted && micStatus.isGranted) {
        final storageStatus = await Permission.storage.status;
        if (!storageStatus.isGranted) {
          final newStorageStatus = await Permission.storage.request();
          if (!newStorageStatus.isGranted) {
            _showSnackBar(context, 'storage_optional'.tr);
          }
        }

        print(
          '[JoinScreen] Permissions: Camera=${cameraStatus.isGranted}, Mic=${micStatus.isGranted}, Storage=${storageStatus.isGranted}',
        );
        debugPrint('[JoinScreen] ► Join → room=$room, name=$name');
        Get.to(() => RoomScreen(roomId: room, displayName: name));
        if (mounted) {
          setState(() {
            nameCtrl.clear();
            roomCtrl.clear();
          });
        }
      } else if (cameraStatus.isPermanentlyDenied ||
          micStatus.isPermanentlyDenied) {
        _showSnackBar(context, 'permissions_denied_settings'.tr);
        await openAppSettings();
      } else {
        _showSnackBar(context, 'permissions_required'.tr);
      }
    } catch (e) {
      print('[JoinScreen] Permission error: $e');
      _showSnackBar(context, 'permission_error'.tr);
    }
  }

  void _showSnackBar(BuildContext context, String message) {
    final cs = Theme.of(context).colorScheme;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: cs.onErrorContainer,
            ),
          ),
          backgroundColor: cs.errorContainer,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeCtrl = Get.find<ThemeController>();
    final langCtrl = Get.find<LanguageProvider>();
    final isPortrait = MediaQuery.of(context).orientation == Orientation.portrait;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Get.isDarkMode;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AnimatedGradientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header with Logo and User Info
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const BrandLogo(size: 48, padding: 8),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(
                              themeCtrl.mode.value == ThemeMode.dark
                                  ? Icons.light_mode
                                  : Icons.dark_mode,
                              color: cs.primary,
                            ),
                            onPressed: () => themeCtrl.toggle(),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Title
                  NeonTitle(
                    text: 'enter_hologram'.tr,
                    colors: [cs.primary, cs.secondary],
                    textAlign: TextAlign.center,
                    style: tt.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontSize: 28,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Subtitle
                  Text(
                    'join_subtitle'.tr, // Assuming a translation key exists or adjust accordingly
                    style: tt.bodyLarge?.copyWith(
                      color: cs.onBackground.withOpacity(0.8),
                      fontSize: 16,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // Form Card
                  GlassCard(
                    tint: cs.primary.withOpacity(0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildTextField(
                            controller: nameCtrl,
                            label: 'your_name'.tr,
                            cs: cs,
                            tt: tt,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 16),
                          _buildTextField(
                            controller: roomCtrl,
                            label: 'room_id'.tr,
                            cs: cs,
                            tt: tt,
                            isDark: isDark,
                          ),
                          const SizedBox(height: 24),
                          _buildButtons(
                            isPortrait,
                            cs,
                            tt,
                            isDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: loadingRoom
          ? Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.surface.withOpacity(0.7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: visibleBorderColor(cs, isDark)),
              ),
              child: const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : null,
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required ColorScheme cs,
    required TextTheme tt,
    required bool isDark,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surface.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: visibleBorderColor(cs, isDark)),
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: tt.bodyMedium?.copyWith(
            color: cs.onSurface.withOpacity(0.6),
            fontSize: 14,
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide.none,
            borderRadius: BorderRadius.circular(12),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: cs.primary),
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.all(16),
        ),
        style: tt.bodyMedium?.copyWith(
          color: cs.onSurface,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildButtons(
    bool isPortrait,
    ColorScheme cs,
    TextTheme tt,
    bool isDark,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: MouseRegion(
            onEnter: (_) => setState(() => _isJoinHovered = true),
            onExit: (_) => setState(() => _isJoinHovered = false),
            child: GestureDetector(
              onTap: loadingRoom ? null : _join,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _isJoinHovered
                        ? [cs.primary, cs.secondary]
                        : [
                            cs.surface.withOpacity(0.7),
                            cs.surface.withOpacity(0.5),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: visibleBorderColor(cs, isDark)),
                ),
                child: Center(
                  child: Text(
                    'join'.tr,
                    style: tt.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: _isJoinHovered ? cs.onPrimary : cs.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: MouseRegion(
            onEnter: (_) => setState(() => _isCreateHovered = true),
            onExit: (_) => setState(() => _isCreateHovered = false),
            child: GestureDetector(
              onTap: loadingRoom ? null : _createRoom,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _isCreateHovered
                        ? [cs.primary, cs.secondary]
                        : [
                            cs.surface.withOpacity(0.7),
                            cs.surface.withOpacity(0.5),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: visibleBorderColor(cs, isDark)),
                ),
                child: Center(
                  child: loadingRoom
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          'create'.tr,
                          style: tt.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: _isCreateHovered ? cs.onPrimary : cs.primary,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color visibleBorderColor(ColorScheme cs, bool isDark) {
    return isDark ? cs.primary.withOpacity(0.3) : cs.primary.withOpacity(0.2);
  }
}