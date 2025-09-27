
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:inspego/screens/auth/service/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:inspego/routes.dart';

enum UserRole { inspector, teacher }

class AuthController extends GetxController {
  var isLoggedIn      = false.obs;
  var isLoading       = true.obs;

  var role            = UserRole.teacher.obs;
  var institution     = ''.obs;     // "2"
  var fullName        = ''.obs;
  var email           = ''.obs;

  var userId          = 0.obs;      // id user
  var inspectorId     = 0.obs;      // id de l’inspecteur (si teacher) — si inspector: = userId
  var chosenInspector = ''.obs;     // nom de l’inspecteur (affiché dans Meetings/HomeShell)

  @override
  void onInit() {
    super.onInit();
    loadSavedLogin();
  }

  Future<void> loadSavedLogin() async {
    isLoading.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token != null && token.isNotEmpty) {
        AuthService.sessionToken = token;

        final userJson = prefs.getString('user_data');
        if (userJson != null) {
          final Map<String, dynamic> u = jsonDecode(userJson);

          final r = ((u['role'] ?? '').toString() == 'teacher')
              ? UserRole.teacher
              : UserRole.inspector;

          final restoredId   = u['id'] is int ? u['id'] as int : int.tryParse('${u['id']}') ?? 0;
          final restoredInst = (u['institution_id'] is int)
              ? u['institution_id'] as int
              : int.tryParse('${u['institution_id'] ?? u['institution']}') ?? 0;
          final restoredInsp = (u['inspector_id'] is int)
              ? u['inspector_id'] as int
              : int.tryParse('${u['inspector_id']}') ?? 0;
          final inspName     = (u['inspector'] ?? '').toString();

          loginAs(
            asRole: r,
            name: (u['name'] ?? '').toString(),
            mail: (u['email'] ?? '').toString(),
            id: restoredId,
            institutionId: restoredInst,
            inspectorIdParam: restoredInsp,
          );
          if (inspName.isNotEmpty) chosenInspector.value = inspName;

          if (kDebugMode) {
            debugPrint('Loaded saved login: '
                '${fullName.value} (Role: ${role.value}, ID: ${userId.value}, Inst: ${institution.value}, InspId: ${inspectorId.value})');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Error loading saved login: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void loginAs({
    required UserRole asRole,
    required String name,
    required String mail,
    int? id,
    int? institutionId,
    int? inspectorIdParam,
  }) {
    role.value       = asRole;
    fullName.value   = name;
    email.value      = mail;
    userId.value     = id ?? 0;
    institution.value = (institutionId ?? 0).toString();

    inspectorId.value = (asRole == UserRole.inspector)
        ? userId.value
        : (inspectorIdParam ?? 0);

    // Fallback pour l’affichage si on n’a pas encore le nom from /groups
    if (asRole == UserRole.teacher) {
      if (chosenInspector.value.isEmpty && inspectorId.value > 0) {
        chosenInspector.value = 'Inspector #${inspectorId.value}';
      }
    } else {
      chosenInspector.value = fullName.value; // l’inspecteur lui-même
    }

    isLoggedIn.value = userId.value > 0;
    _saveLogin();

    if (kDebugMode) {
      debugPrint('Logged in as: $name (ID: ${userId.value}, Inst: ${institution.value}, '
          'Role: ${asRole.name}, InspId: ${inspectorId.value})');
    }
  }

  Future<void> _saveLogin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', AuthService.sessionToken ?? '');
      final instId = int.tryParse(institution.value) ?? 0;

      await prefs.setString('user_data', jsonEncode({
        'role': role.value.toString().split('.').last,
        'id':   userId.value,
        'name': fullName.value,
        'email': email.value,
        'institution': institution.value, // string
        'institution_id': instId,         // int
        'inspector_id': inspectorId.value,
        'inspector': chosenInspector.value,
      }));
      if (kDebugMode) debugPrint('Saved login data to prefs');
    } catch (e) {
      if (kDebugMode) debugPrint('Error saving login: $e');
    }
  }

void logout() async {
    try {
      if (AuthService.sessionToken != null &&
          AuthService.sessionToken!.isNotEmpty) {
        final res = await AuthService.logout();
        if (kDebugMode) debugPrint('Backend logout response: $res');
      }

      // Clear local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_data');

      // Clear AuthController state
      isLoggedIn.value = false;
      fullName.value = '';
      email.value = '';
      institution.value = '';
      chosenInspector.value = '';
      userId.value = 0;
      inspectorId.value = 0;

      AuthService.sessionToken = null;

      if (kDebugMode) debugPrint('User logged out successfully');

      if (Get.currentRoute != AppRoutes.welcome) {
        Get.offAllNamed(AppRoutes.welcome);
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('Error during logout: $e');
        debugPrint('$st');
      }
      Get.offAllNamed(AppRoutes.welcome);
    }
  }
}
