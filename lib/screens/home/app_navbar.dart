import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:get/get.dart';
import 'package:inspego/controllers/auth_controller.dart';
import 'package:flutter/services.dart'; // Add this for ScaffoldMessenger if needed

class AppNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTabChange;
  final bool glass;

  const AppNavBar({
    super.key,
    required this.index,
    required this.onTabChange,
    this.glass = false,
  });

  static const double _barHeight = 64;

  static const Color brandOrange     = Color(0xFFF08A00);
  static const Color brandBlue       = Color(0xFF173D62);
  static const Color brandOrangeDark = Color(0xFFC26F00);

  // ⬇️ Articles (index 3) retiré — liste réduite à 4 icônes
  static const List<IconData> _icons = [
    Icons.chat_bubble_rounded,     // 0: Chats
    Icons.forum_rounded,           // 1: Forum
    Icons.calendar_today_rounded,  // 2: Calendrier
    Icons.settings_rounded,        // 3: Paramètres
  ];

  @override
  Widget build(BuildContext context) {
    final authCtrl = Get.find<AuthController>();
    final bool isVisitor = !authCtrl.isLoggedIn.value;

    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final safeBottom = MediaQuery.of(context).viewPadding.bottom;

    final barColor = cs.surface.withOpacity(0.85);
    final buttonColor = cs.secondary;
    final iconColor = cs.onSurface.withOpacity(0.85);
    final activeIconColor = cs.onSecondary;
    final inactiveIconColor = isDark ? brandOrangeDark : iconColor;

    // NOTE: Conserve ta logique existante (même si l’utilisation d’AnimationController
    // dans un StatelessWidget n’est normalement pas valide sans TickerProvider).
    final shakeControllers = List.generate(4, (_) => AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: Navigator.of(context),
    )..repeat(reverse: true));

    final nav = CurvedNavigationBar(
      index: index.clamp(0, 3), // ⬅️ clamp à 3 (4 items: 0..3)
      height: _barHeight,
      backgroundColor: Colors.transparent,
      color: barColor,
      buttonBackgroundColor: buttonColor,
      animationCurve: Curves.fastOutSlowIn,
      animationDuration: const Duration(milliseconds: 320),

      // 4 items uniquement
      items: List.generate(4, (i) {
        final Color itemColor = index == i ? activeIconColor : inactiveIconColor;

        // Plus d’exception “i != 3” (Articles supprimé) → si visiteur, on verrouille tous les onglets
        if (isVisitor) {
          return AnimatedBuilder(
            animation: shakeControllers[i],
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 - (shakeControllers[i].value * 0.1),
                child: Text('🔒', style: TextStyle(fontSize: 24, color: itemColor)),
              );
            },
          );
        }

        return Icon(_icons[i], color: itemColor);
      }),

      onTap: (i) {
        if (isVisitor) {
          shakeControllers[i].forward().then((_) => shakeControllers[i].reset());
          if (context.mounted) {
            final names = ['Chats', 'Forum', 'Calendrier', 'Paramètres']; // 4 labels
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Connectez-vous pour accéder à ${names[i]}',
                  style: TextStyle(color: cs.onSurface),
                ),
                backgroundColor: cs.secondary,
                duration: const Duration(seconds: 2),
                action: SnackBarAction(
                  label: 'Se connecter',
                  textColor: cs.onSecondary,
                  onPressed: () {
                    Get.toNamed('/login');
                  },
                ),
              ),
            );
          }
          return;
        }
        onTabChange(i);
      },
      letIndexChange: (i) => true,
    );

    final labels = IgnorePointer(
      ignoring: true,
      child: Padding(
        padding: EdgeInsets.only(bottom: safeBottom + 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: const [
            _Label('', selected: false), // Chats
            _Label('', selected: false), // Forum
            _Label('', selected: false), // Calendrier
            _Label('', selected: false), // Paramètres
          ],
        ),
      ),
    );

    final barWithGlass = glass
        ? ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: nav,
            ),
          )
        : nav;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: _barHeight + safeBottom + 8,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Positioned.fill(child: labels),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: barWithGlass,
            ),
          ],
        ),
      ),
    );
  }
}

// _Label inchangé
class _Label extends StatelessWidget {
  final String text;
  final bool selected;
  const _Label(this.text, {required this.selected});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const brandOrange = AppNavBar.brandOrange;
    const brandBlue   = Color.fromRGBO(23, 61, 98, 1);

    return SizedBox(
      width: 52,
      child: Text(
        text,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.fade,
        style: TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected
              ? (isDark ? brandOrange : brandBlue)
              : Colors.transparent,
          height: 1.0,
        ),
      ),
    );
  }
}
