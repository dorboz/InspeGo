// lib/routes.dart (updated for GetX navigation)
import 'package:get/get.dart';
import 'package:flutter/material.dart';

import 'package:inspego/welcomScreen/intro_screen.dart';
import 'package:inspego/screens/auth/login_screen.dart';
import 'package:inspego/screens/auth/register_screen.dart';
import 'package:inspego/screens/auth/forgot_password_screen.dart';
import 'package:inspego/screens/auth/verify_email_screen.dart';
import 'package:inspego/screens/home/tabs/meeting/views/join_screen.dart';
import 'package:inspego/screens/home/tabs/meeting/views/room_screen.dart';
import 'package:inspego/welcomScreen/welcome_screen.dart';
import 'package:inspego/screens/home/tabs/setting/chat_bot_screens/chatbot_screen.dart';
import 'package:inspego/screens/home/home_shell.dart';

class SharedAxisX extends CustomTransition {
  SharedAxisX();

  @override
  Widget buildTransition(
    BuildContext context,
    Curve? curve,
    Alignment? alignment,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final fade  = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    final slide = Tween<Offset>(begin: const Offset(0, .06), end: Offset.zero)
        .chain(CurveTween(curve: Curves.easeOutCubic))
        .animate(animation);
    final scale = Tween<double>(begin: .985, end: 1.0)
        .chain(CurveTween(curve: Curves.easeOutCubic))
        .animate(animation);

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: ScaleTransition(scale: scale, child: child),
      ),
    );
  }
}

class AppRoutes {
  static const intro    = '/intro';
  static const welcome  = '/';
  static const register = '/register';
  static const login    = '/login';
  static const forgot   = '/forgot';
  static const verify   = '/verify-email'; 
  static const home     = '/home';
  static const chatbot  = '/chatbot';
  static const joinRoom = '/join';
  static const room = '/room';

  static final pages = <GetPage>[
    GetPage(name: intro,    page: () => const IntroScreen()),
    GetPage(name: welcome,  page: () => const WelcomeScreen()),
    GetPage(name: register, page: () => const RegisterScreen()),
    GetPage(name: login,    page: () => const LoginScreen()),
    GetPage(
      name: forgot,
      page: () => const ForgotPasswordScreen(),
      customTransition:  SharedAxisX(),
      transitionDuration: const Duration(milliseconds: 520),
    ),
    // ⬇️ NEW: même transition avancée
    GetPage(
      name: verify,
      page: () => const VerifyEmailScreen(),
      customTransition:  SharedAxisX(),
      transitionDuration: const Duration(milliseconds: 520),
    ),
    GetPage(name: home,     page: () => const HomeShell()),
    GetPage(name: chatbot,  page: () => const ChatbotScreen()),
     GetPage(
      name: joinRoom,
      page: () => const JoinScreen(),
      customTransition: SharedAxisX(),
      transitionDuration: const Duration(milliseconds: 520),
    ),
    GetPage(
      name: room,
      page: () {
        final args = Get.arguments as Map<String, dynamic>?;
        return RoomScreen(
          roomId: args?['room'] ?? '',
          displayName: args?['name'] ?? 'User',
        );
      },
      customTransition: SharedAxisX(),
      transitionDuration: const Duration(milliseconds: 520),
    ),
  ];
}
