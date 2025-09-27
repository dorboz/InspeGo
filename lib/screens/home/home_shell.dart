import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:inspego/screens/home/tabs/chat/controller/chat_controller.dart';
import 'package:inspego/screens/home/tabs/chat/views/groups_pane.dart';
import 'package:inspego/screens/home/tabs/chat/views/teachers_pane.dart';
import 'package:inspego/screens/home/tabs/meeting/views/join_screen.dart';
import 'package:inspego/screens/home/tabs/setting/SettingsTab.dart';
import 'package:inspego/controllers/auth_controller.dart';
// ⛔️ SUPPRIMÉ: import de ShowArtcile.dart
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/screens/home/app_navbar.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with TickerProviderStateMixin {
  int idx = 0;
  late PageController _pc;
  late List<Widget> tabs;

  @override
  void initState() {
    super.initState();

    final auth = Get.find<AuthController>();
    final bool isVisitor = !auth.isLoggedIn.value;

    if (!Get.isRegistered<ChatController>()) {
      Get.put(ChatController());
    }

    // ⬇️ Plus d’onglet Article ⇒ page initiale sûre = 0
    final int initialPage = 0;

    idx = initialPage;
    _pc = PageController(initialPage: initialPage);

    // ⬇️ 4 onglets: Chat 1–1, Chat group, Réunion, Paramètres
    tabs = const [
      TeachersPane(),
      GroupsPane(),
      JoinScreen(),
      SettingsTab(),
    ];
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final ctrl = Get.find<ChatController>();

    // ⬇️ Titres alignés sur 4 onglets
    final titles = ['Chat', 'Group', 'Réunion', 'Paramètres'];

    const double navHeight = 64;
    final double safeBottom = MediaQuery.of(context).viewPadding.bottom;
    final double bottomPad = navHeight + safeBottom + 8;

    return Obx(() {
      String currentTitle = titles[idx];
      Widget? currentLeading;
      List<Widget> currentActions = [];

      final chat = ctrl.currentChat.value;
      if (chat != null) {
        if ((idx == 0 && chat.type == ChatType.direct) ||
            (idx == 1 && chat.type == ChatType.group)) {
          currentTitle = chat.title;
          currentLeading = IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => ctrl.closeChat(),
          );
          if (chat.type == ChatType.group) {
            currentActions.add(
              IconButton(
                onPressed: () => ctrl.showGroupParticipants(context),
                icon: const Icon(Icons.people),
              ),
            );
          }
        }
      }

      return Scaffold(
        extendBody: true,
        appBar: AppBar(
          leading: currentLeading,
          automaticallyImplyLeading: false,
          actions: currentActions,
          title: Text(
            currentTitle,
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.orange
                  : Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.black
              : Colors.white,
          foregroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.orange
              : Colors.black,
          elevation: 0,
          centerTitle: true,
        ),
        backgroundColor: const Color.fromARGB(0, 234, 7, 7),
        body: AnimatedGradientBackground(
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomPad),
            child: PageView(
              controller: _pc,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              onPageChanged: (i) {
                if ((idx == 0 || idx == 1) && ctrl.currentChat.value != null) {
                  ctrl.closeChat();
                }
                setState(() => idx = i);
              },
              children: tabs,
            ),
          ),
        ),
        bottomNavigationBar: AppNavBar(
          index: idx,
          onTabChange: (i) {
            setState(() => idx = i);
            _pc.animateToPage(
              i,
              duration: const Duration(milliseconds: 360),
              curve: Curves.fastOutSlowIn,
            );
          },
          glass: false,
        ),
      );
    });
  }
}
