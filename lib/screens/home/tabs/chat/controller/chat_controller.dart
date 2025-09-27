import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:inspego/controllers/auth_controller.dart';
import 'package:inspego/screens/auth/service/auth_service.dart';
import 'package:inspego/screens/home/tabs/chat/model/chat_models.dart';
import 'package:inspego/screens/home/tabs/chat/model/user_lite.dart';
import 'package:inspego/screens/home/tabs/chat/service/chat_service.dart';
import 'package:inspego/widgets/shared_widgets.dart';

enum ChatType { direct, group }

class ChatView {
  final ChatType type;
  final int threadId;
  final String title;
  final UserLite? peer;

  ChatView({
    required this.type,
    required this.threadId,
    required this.title,
    this.peer,
  });
}

class ChatController extends GetxController {
  ChatService? _api;

  // Mon identité & contexte
  int myUserId = 0;
  int myInstitutionId = 0;
  int effectiveInspectorId = 0;

  // Teachers (1v1)
  final teachers = <UserLite>[].obs;
  final loadingTeachers = false.obs;
  final errorTeachers = RxnString();

  // Group
  final groupTeachers = <UserLite>[].obs;
  final loadingGroups = false.obs;
  final errorGroups = RxnString();
  GroupHeader? groupHeader;

  // Messages
  final messages = <Message>[].obs;
  final typingUserIds = <int>[].obs;
  final isSending = false.obs;

  final currentChat = Rx<ChatView?>(null);

  int? _currentThreadId;
  Timer? _pollTimer;
  Timer? _heartbeatTimer;

  @override
  void onInit() {
    super.onInit();
    final auth = Get.find<AuthController>();

    everAll([auth.isLoading, auth.isLoggedIn], (_) {
      if (!auth.isLoading.value && auth.isLoggedIn.value) _bootstrap();
    });
    if (!auth.isLoading.value && auth.isLoggedIn.value) _bootstrap();
  }

  void _bootstrap() {
    final auth = Get.find<AuthController>();
    final token = AuthService.sessionToken ?? '';

    myUserId = auth.userId.value;
    myInstitutionId = int.tryParse(auth.institution.value) ?? 0;
    effectiveInspectorId = (auth.role.value == UserRole.inspector)
        ? myUserId
        : auth.inspectorId.value;

    if (kDebugMode) {
      debugPrint('[ChatController] bootstrap userId=$myUserId inst=$myInstitutionId '
          'effectiveInspectorId=$effectiveInspectorId role=${auth.role.value}');
    }

    if (myUserId <= 0 || myInstitutionId <= 0 || effectiveInspectorId <= 0) {
      final msg = 'Identifiants invalides (user=$myUserId, inst=$myInstitutionId, insp=$effectiveInspectorId).';
      errorTeachers.value = msg;
      errorGroups.value = msg;
      return;
    }

    _api = ChatService(token);

    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      _api?.heartbeat().catchError((e) {
        if (kDebugMode) debugPrint('[ChatController] heartbeat error: $e');
      });
    });

    fetchTeachers();
    fetchGroupContext();
  }

  Future<void> fetchTeachers() async {
    final api = _api;
    if (api == null) return;
    errorTeachers.value = null;
    loadingTeachers.value = true;
    try {
      if (kDebugMode) {
        debugPrint('[ChatController] GET /inspectors/$effectiveInspectorId/teachers');
      }
      final list = await api.teachersOfInspector(effectiveInspectorId);

      final me = myUserId;
      teachers.assignAll(list.where((u) => u.id != me).toList());
    } catch (e) {
      errorTeachers.value = e.toString();
    } finally {
      loadingTeachers.value = false;
    }
  }

  Future<void> fetchGroupContext() async {
    final api = _api;
    if (api == null) return;
    errorGroups.value = null;
    loadingGroups.value = true;
    try {
      if (kDebugMode) {
        debugPrint('[ChatController] GET /groups/institution/$myInstitutionId/inspector/$effectiveInspectorId');
      }
      final payload = await api.groupsByInstitutionInspector(myInstitutionId, effectiveInspectorId);

      groupTeachers.assignAll(payload.teachers.where((u) => u.id != myUserId));
      groupHeader = GroupHeader(
        institutionId: payload.info.institutionId,
        inspectorId: payload.info.inspectorId,
        inspectorName: payload.info.inspectorName,
        teacherCount: payload.teachers.length,
      );

      final auth = Get.find<AuthController>();
      if (payload.info.inspectorName.isNotEmpty) {
        auth.chosenInspector.value = payload.info.inspectorName;
      }
    } catch (e) {
      errorGroups.value = e.toString();
    } finally {
      loadingGroups.value = false;
    }
  }

  Future<Thread> openDirectThread(UserLite teacher) async {
    final api = _api!;
    final th = await api.ensureDirectThread(teacher.id);
    _currentThreadId = th.id;
    await _loadThread(th.id);
    _startPolling(th.id);
    currentChat.value = ChatView(
      type: ChatType.direct,
      threadId: th.id,
      title: teacher.name,
      peer: teacher,
    );
    return th;
  }

  Future<Thread> openGroupThread() async {
    final api = _api!;
    if (groupHeader == null) {
      await fetchGroupContext();
    }
    final th = await api.ensureGroupThread(
      inspectorId: effectiveInspectorId,
      institutionId: myInstitutionId,
    );
    _currentThreadId = th.id;
    await _loadThread(th.id);
    _startPolling(th.id);
    final title = (groupHeader == null)
        ? 'group_chat'.tr
        : '${'group'.tr} — ${'institution'.tr} ${groupHeader!.institutionId}';
    currentChat.value = ChatView(
      type: ChatType.group,
      threadId: th.id,
      title: title,
    );
    return th;
  }

  void closeChat() {
    currentChat.value = null;
    messages.clear();
    typingUserIds.clear();
    _pollTimer?.cancel();
    _currentThreadId = null;
  }

  Future<void> _loadThread(int threadId) async {
    final api = _api!;
    final list = await api.listMessages(threadId, myUserId, limit: 80);
    messages.assignAll(list);
    api.markRead(threadId).ignore();
    _refreshTyping(threadId);
  }

  void _startPolling(int threadId) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        final api = _api;
        if (api == null) return;
        final latest = await api.listMessages(threadId, myUserId, limit: 80);
        if (latest.length != messages.length ||
            (latest.isNotEmpty && messages.isNotEmpty && latest.last.id != messages.last.id)) {
          messages.assignAll(latest);
          api.markRead(threadId).ignore();
        }
        _refreshTyping(threadId);
      } catch (e) {
        if (kDebugMode) debugPrint('[ChatController] polling error: $e');
      }
    });
  }

  Future<void> _refreshTyping(int threadId) async {
    try {
      final api = _api;
      if (api == null) return;
      final who = await api.typingWho(threadId);
      typingUserIds.assignAll(who.where((id) => id != myUserId));
    } catch (e) {
      if (kDebugMode) debugPrint('[ChatController] typing error: $e');
    }
  }

  Future<void> send(String text) async {
    final api = _api;
    if (api == null || _currentThreadId == null || text.trim().isEmpty) return;
    isSending.value = true;
    try {
      final msg = await api.sendMessage(_currentThreadId!, text.trim(), myUserId);
      messages.add(msg);
      await api.setTyping(_currentThreadId!, false);
      await api.markRead(_currentThreadId!);
    } finally {
      isSending.value = false;
    }
  }

  Future<void> setTyping(bool v) async {
    final api = _api;
    if (api == null || _currentThreadId == null) return;
    api.setTyping(_currentThreadId!, v).ignore();
  }

  Future<void> showGroupParticipants(BuildContext context) async {
    final gh = groupHeader;
    if (gh == null) return;

    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Get.isDarkMode;
    final isArabic = Get.locale?.languageCode == 'ar';
    final teachers = groupTeachers;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        final modalCs = Theme.of(modalContext).colorScheme;
        final modalTt = Theme.of(modalContext).textTheme;
        return DraggableScrollableSheet(
          initialChildSize: 0.55,
          minChildSize: 0.40,
          maxChildSize: 0.90,
          builder: (_, scroll) {
            return ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  color: modalCs.surface.withOpacity(.85),
                  child: ListView(
                    controller: scroll,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: modalCs.outlineVariant,
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                      NeonTitle(
                        text: 'participants'.tr,
                        colors: [modalCs.primary, modalCs.secondary],
                        textAlign: TextAlign.center,
                        style: modalTt.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      if (gh != null)
                        Text(
                          '${'institution'.tr} ${gh.institutionId} • ${'inspector'.tr} ${gh.inspectorName}',
                          textAlign: TextAlign.center,
                          style: modalTt.bodyMedium?.copyWith(color: modalCs.onSurfaceVariant),
                        ),
                      const SizedBox(height: 16),

                      if (gh != null)
                        ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.verified_user_rounded)),
                          title: Text(
                            gh.inspectorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: modalTt.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text('inspector'.tr, style: modalTt.bodySmall),
                        ),

                      const SizedBox(height: 8),
                      Text('teachers'.tr,
                          style: modalTt.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),

                      ...teachers.map((t) => ListTile(
                            leading: CircleAvatar(
                              backgroundImage:
                                  (t.avatarUrl != null) ? NetworkImage(t.avatarUrl!) : null,
                              child: (t.avatarUrl == null)
                                  ? Text(t.name.isEmpty ? '?' : t.name[0].toUpperCase())
                                  : null,
                            ),
                            title: Text(t.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: modalTt.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                            subtitle: Text(
                              t.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: modalTt.bodySmall?.copyWith(color: modalCs.onSurfaceVariant),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.circle,
                                    size: 10,
                                    color: t.online ? Colors.greenAccent : modalCs.outline),
                                const SizedBox(width: 6),
                                Text(t.online ? 'online'.tr : 'offline'.tr,
                                    style: modalTt.bodySmall?.copyWith(color: modalCs.onSurfaceVariant)),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void onClose() {
    closeChat();
    _pollTimer?.cancel();
    _heartbeatTimer?.cancel();
    super.onClose();
  }
}

class GroupHeader {
  final int institutionId;
  final int inspectorId;
  final String inspectorName;
  final int teacherCount;
  GroupHeader({
    required this.institutionId,
    required this.inspectorId,
    required this.inspectorName,
    required this.teacherCount,
  });
}