// lib/screens/auth/register_screen.dart (updated with GlassCard for glass effect, refined layout for beauty and organization)
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/Get.dart';
import 'package:inspego/controllers/theme_controller.dart';
import 'package:inspego/core/app_colors.dart';
import 'package:inspego/provider/language_provider.dart';
import 'package:inspego/routes.dart';
import 'package:inspego/screens/auth/service/auth_service.dart';
import 'package:inspego/screens/auth/service/institution_service.dart';
import 'package:inspego/screens/auth/models/institution_models.dart';
import 'package:inspego/widgets/animated_background.dart';
import 'package:inspego/widgets/brand_logo.dart';
import 'package:inspego/widgets/shared_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final AnimationController _intro;
  late final AnimationController _pulseCtrl;
  late final AnimationController _haloCtrl;

  String _role = 'inspector';
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _password2 = TextEditingController();

  List<Institution> _institutions = const [];
  Institution? _selectedInstitution;
  List<InspectorBrief> _inspectors = const [];
  InspectorBrief? _selectedInspector;

  bool _remember = true;
  bool _loading = false;
  bool _loadingInstitutions = true;
  bool _loadingInspectors = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
    _haloCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..repeat();
    _loadInstitutions();
  }

  @override
  void dispose() {
    _intro.dispose();
    _pulseCtrl.dispose();
    _haloCtrl.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _password2.dispose();
    super.dispose();
  }

  Future<void> _loadInstitutions() async {
    setState(() => _loadingInstitutions = true);
    final res = await InstitutionService.allInstitutions();
    setState(() => _loadingInstitutions = false);

    if (res.isOk && (res.data ?? []).isNotEmpty) {
      _institutions = res.data!;
      _selectedInstitution = _institutions.first;
      if (_role == 'teacher') {
        _loadInspectorsForInstitution(_selectedInstitution!.id);
      } else {
        setState(() {});
      }
    } else {
      Get.snackbar('institutions_error'.tr, res.error?.message ?? 'failed_load_institutions'.tr, snackPosition: SnackPosition.BOTTOM);
      setState(() {});
    }
  }

  Future<void> _loadInspectorsForInstitution(int institutionId) async {
    setState(() {
      _loadingInspectors = true;
      _inspectors = const [];
      _selectedInspector = null;
    });
    final res = await InstitutionService.inspectorsByInstitution(institutionId);
    setState(() => _loadingInspectors = false);

    if (res.isOk) {
      _inspectors = res.data ?? const [];
      if (_inspectors.isNotEmpty) {
        _selectedInspector = _inspectors.first;
      }
    } else {
      Get.snackbar('inspectors_error'.tr, res.error?.message ?? 'failed_load_inspectors'.tr, snackPosition: SnackPosition.BOTTOM);
    }
    setState(() {});
  }

  Future<void> _doRegister() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedInstitution == null) {
      Get.snackbar('institution'.tr, 'institution_required'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    if (_role == 'teacher' && _selectedInspector == null) {
      Get.snackbar('inspector'.tr, 'inspector_required'.tr, snackPosition: SnackPosition.BOTTOM);
      return;
    }

    setState(() => _loading = true);
    final res = await AuthService.register(
      role: _role,
      name: _name.text,
      email: _email.text,
      password: _password.text,
      passwordConfirmation: _password2.text,
      institutionId: _selectedInstitution!.id,
      inspectorId: _role == 'teacher' ? _selectedInspector?.id : null,
    );
    setState(() => _loading = false);

    if (res.isOk) {
      AuthService.sessionToken = null;
      Get.snackbar('account_created'.tr, 'otp_sent'.tr, snackPosition: SnackPosition.BOTTOM);
      Get.offNamed(AppRoutes.verify, arguments: {'email': _email.text.trim()});
    } else {
      final msg = res.error?.message ?? 'register_failed'.tr;
      final errs = res.error?.details;
      final pretty = (errs != null && errs.isNotEmpty) ? ' • ${errs.values.join(' • ')}' : '';
      Get.snackbar('error'.tr, '$msg$pretty', snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeCtrl = Get.find<ThemeController>();
    return Obx(() {
      final mode = themeCtrl.mode.value;
      final platformDark = MediaQuery.of(context).platformBrightness == Brightness.dark;
      final isDark = (mode == ThemeMode.dark) || (mode == ThemeMode.system && platformDark);
      final _ = Get.find<LanguageProvider>().currentLocale.value;
      final cs = Theme.of(context).colorScheme;
      final tt = Theme.of(context).textTheme;

      return Scaffold(
        backgroundColor: Colors.transparent,
        body: AnimatedGradientBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                const SizedBox(height: 24),
                _TopBar(isDark: isDark, colorScheme: cs),
                Expanded(
                  child: SingleChildScrollView(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 600),
                          child: FadeTransition(
                            opacity: CurvedAnimation(parent: _intro, curve: Curves.easeOut),
                            child: SlideTransition(
                              position: Tween(begin: const Offset(0, .06), end: Offset.zero)
                                  .chain(CurveTween(curve: Curves.easeOutCubic))
                                  .animate(_intro),
                              child: GlassCard(
                                tint: isDark ? AppColors.blueDark : cs.primary,
                                radius: 20,
                                padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
                                child: Form(
                                  key: _formKey,
                                  child: SingleChildScrollView(
                                    physics: const NeverScrollableScrollPhysics(),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedBuilder(
                                          animation: _intro,
                                          builder: (_, __) {
                                            final t = Curves.easeOutBack.transform(_intro.value);
                                            return Transform.scale(
                                              scale: 0.88 + 0.12 * t,
                                              child: const BrandLogo(size: 140, padding: 12),
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 20),
                                        NeonTitle(
                                          text: 'sign_up'.tr,
                                          colors: [cs.primary, cs.secondary],
                                          textAlign: TextAlign.center,
                                          style: tt.headlineSmall?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            height: 0.95,
                                            letterSpacing: -0.5,
                                            fontSize: 28,
                                          ),
                                        ),
                                        const SizedBox(height: 20),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _ToggleChip(
                                                emoji: '🕵️',
                                                label: 'inspector'.tr,
                                                selected: _role == 'inspector',
                                                onSelected: (_) => setState(() {
                                                  _role = 'inspector';
                                                  _selectedInspector = null;
                                                  _inspectors = const [];
                                                }),
                                                cs: cs,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: _ToggleChip(
                                                emoji: '👩‍🏫',
                                                label: 'teacher'.tr,
                                                selected: _role == 'teacher',
                                                onSelected: (_) {
                                                  setState(() => _role = 'teacher');
                                                  if (_selectedInstitution != null) {
                                                    _loadInspectorsForInstitution(_selectedInstitution!.id);
                                                  }
                                                },
                                                cs: cs,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        TextFormField(
                                          controller: _name,
                                          decoration: InputDecoration(
                                            labelText: 'full_name'.tr,
                                            prefixIcon: const Padding(
                                              padding: EdgeInsets.all(12),
                                              child: Text('👤', style: TextStyle(fontSize: 20)),
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                          ),
                                          validator: (v) => (v == null || v.isEmpty) ? 'required'.tr : null,
                                        ),
                                        const SizedBox(height: 16),
                                        TextFormField(
                                          controller: _email,
                                          keyboardType: TextInputType.emailAddress,
                                          decoration: InputDecoration(
                                            labelText: 'email'.tr,
                                            prefixIcon: const Padding(
                                              padding: EdgeInsets.all(12),
                                              child: Text('📧', style: TextStyle(fontSize: 20)),
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                          ),
                                          validator: (v) => (v == null || v.isEmpty) ? 'required'.tr : null,
                                        ),
                                        const SizedBox(height: 16),
                                        DropdownButtonFormField<Institution>(
                                          value: _selectedInstitution,
                                          isExpanded: true,
                                          decoration: InputDecoration(
                                            labelText: 'institution'.tr,
                                            prefixIcon: const Padding(
                                              padding: EdgeInsets.all(12),
                                              child: Text('🏫', style: TextStyle(fontSize: 20)),
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                          ),
                                          items: _institutions
                                              .map((i) => DropdownMenuItem<Institution>(
                                                    value: i,
                                                    child: Text(i.name, overflow: TextOverflow.ellipsis),
                                                  ))
                                              .toList(),
                                          onChanged: _loadingInstitutions ? null : (inst) {
                                            _selectedInstitution = inst;
                                            if (_role == 'teacher' && inst != null) {
                                              _loadInspectorsForInstitution(inst.id);
                                            } else {
                                              setState(() {});
                                            }
                                          },
                                          validator: (_) => _selectedInstitution == null ? 'required'.tr : null,
                                        ),
                                        if (_loadingInstitutions) ...[
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              SizedBox(
                                                width: 16,
                                                height: 16,
                                                child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
                                              ),
                                              const SizedBox(width: 8),
                                              Text('loading_institutions'.tr, style: TextStyle(color: cs.onSurface.withOpacity(0.75))),
                                            ],
                                          ),
                                        ],
                                        const SizedBox(height: 16),
                                        if (_role == 'teacher') ...[
                                          DropdownButtonFormField<InspectorBrief>(
                                            value: _selectedInspector,
                                            isExpanded: true,
                                            decoration: InputDecoration(
                                              labelText: 'inspector'.tr,
                                              prefixIcon: const Padding(
                                                padding: EdgeInsets.all(12),
                                                child: Text('🕵️', style: TextStyle(fontSize: 20)),
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(12),
                                                borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                                              ),
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                            ),
                                            items: _inspectors
                                                .map((ins) => DropdownMenuItem<InspectorBrief>(
                                                      value: ins,
                                                      child: Text(ins.name, overflow: TextOverflow.ellipsis),
                                                    ))
                                                .toList(),
                                            onChanged: _loadingInspectors ? null : (insp) {
                                              _selectedInspector = insp;
                                              setState(() {});
                                            },
                                            validator: (_) => _selectedInspector == null ? 'required'.tr : null,
                                          ),
                                          if (_loadingInspectors) ...[
                                            const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child: CircularProgressIndicator(strokeWidth: 2, color: cs.primary),
                                                ),
                                                const SizedBox(width: 8),
                                                Text('loading_inspectors'.tr, style: TextStyle(color: cs.onSurface.withOpacity(0.75))),
                                              ],
                                            ),
                                          ],
                                          const SizedBox(height: 16),
                                        ],
                                        TextFormField(
                                          controller: _password,
                                          obscureText: true,
                                          decoration: InputDecoration(
                                            labelText: 'password'.tr,
                                            prefixIcon: const Padding(
                                              padding: EdgeInsets.all(12),
                                              child: Text('🔒', style: TextStyle(fontSize: 20)),
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                          ),
                                          validator: (v) => (v == null || v.length < 6) ? 'min_6_chars'.tr : null,
                                        ),
                                        const SizedBox(height: 16),
                                        TextFormField(
                                          controller: _password2,
                                          obscureText: true,
                                          decoration: InputDecoration(
                                            labelText: 'confirm_password'.tr,
                                            prefixIcon: const Padding(
                                              padding: EdgeInsets.all(12),
                                              child: Text('🔄', style: TextStyle(fontSize: 20)),
                                            ),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(12),
                                              borderSide: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
                                            ),
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                          ),
                                          validator: (v) => (v != _password.text) ? 'passwords_no_match'.tr : null,
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Checkbox(
                                              value: _remember,
                                              onChanged: (v) => setState(() => _remember = v ?? false),
                                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(child: Text('remember_me'.tr)),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        _GradientButton(
                                          text: _loading ? 'please_wait'.tr : 'signup'.tr,
                                          onPressed: _loading ? null : _doRegister,
                                          icon: _loading ? '⏳' : '🚀',
                                          cs: cs,
                                        ),
                                        const SizedBox(height: 24),
                                        TextLinkCta(
                                          emoji: '🔐',
                                          label: 'already_have_account'.tr,
                                          onTap: () => Get.offNamed(AppRoutes.login),
                                          from: cs.secondary,
                                          to: cs.primary,
                                          disabledColor: cs.onSurface.withOpacity(0.5),
                                          alignEnd: true,
                                          fontSize: 18,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _GradientButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final String icon;
  final ColorScheme cs;

  const _GradientButton({
    required this.text,
    required this.onPressed,
    required this.icon,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [cs.primary, cs.secondary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: cs.primary.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(icon, style: const TextStyle(fontSize: 20, color: Colors.white)),
            const SizedBox(width: 8),
            Text(
              text,
              style: tt.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  final String emoji;
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final ColorScheme cs;

  const _ToggleChip({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onSelected,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onSelected(true),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? cs.primary.withOpacity(0.2) : cs.surface.withOpacity(0.14),
          border: Border.all(color: cs.outlineVariant.withOpacity(0.40), width: 1.2),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: cs.primary.withOpacity(0.20),
                    blurRadius: 16,
                    spreadRadius: 0.6,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: selected ? cs.primary : cs.onSurface,
                  fontSize: 16,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Enhanced Top Bar with Glass Pill Emoji (reused from Intro/Welcome)
class _TopBar extends StatelessWidget {
  final bool isDark;
  final ColorScheme colorScheme;

  const _TopBar({required this.isDark, required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    final themeCtrl = Get.find<ThemeController>();
    final langCtrl = Get.find<LanguageProvider>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Dark/Light Mode
          GestureDetector(
            onTap: () => themeCtrl.toggle(),
            child: GlassPillEmoji(
              emoji: isDark ? '☀️' : '🌙',
              tooltip: isDark ? 'switch_to_light'.tr : 'switch_to_dark'.tr,
              bg: colorScheme.surface.withOpacity(0.5),
              border: visibleBorderColor(colorScheme, isDark),
              textColor: colorScheme.onSurface,
            ),
          ),

          // Language Picker
          PopupMenuButton<Locale>(
            tooltip: langCtrl.getCurrentLanguageName(),
            onSelected: (locale) => langCtrl.updateLocale(locale),
            itemBuilder: (_) => langCtrl.supportedLocales.map((locale) {
              return PopupMenuItem<Locale>(
                value: locale,
                child: Text(
                  '${langCtrl.getLanguageEmoji(locale)}  ${langCtrl.getLanguageName(locale)}',
                  style: TextStyle(fontSize: 18),
                ),
              );
            }).toList(),
            child: GlassPillEmoji(
              emoji: langCtrl.getCurrentLanguageEmoji(),
              tooltip: langCtrl.getCurrentLanguageName(),
              bg: colorScheme.surface.withOpacity(0.5),
              border: visibleBorderColor(colorScheme, isDark),
              textColor: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}