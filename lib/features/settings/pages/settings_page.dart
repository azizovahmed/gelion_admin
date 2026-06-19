import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/theme_extensions.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../core/widgets/image_picker_field.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/soft_card.dart';
import '../../../data/models/app_user.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/storage_service.dart';

const _notificationKeyOrders = 'notify_orders';
const _notificationKeyProducts = 'notify_products';
const _notificationKeyAnalytics = 'notify_analytics';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = Responsive.isMobile(context);
    final admin = ref.watch(currentAdminProvider).valueOrNull;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'settings.title'.tr(),
            subtitle: 'settings.subtitle'.tr(),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 1000;
              final left = Column(
                children: [
                  _ProfileCard(admin: admin),
                  const SizedBox(height: 20),
                  const _SecurityCard(),
                ],
              );
              final right = Column(
                children: const [
                  _AppearanceCard(),
                  SizedBox(height: 20),
                  _NotificationsCard(),
                  SizedBox(height: 20),
                  _FirebaseCard(),
                ],
              );
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: left),
                    const SizedBox(width: 20),
                    Expanded(flex: 5, child: right),
                  ],
                );
              }
              return Column(children: [left, const SizedBox(height: 20), right]);
            },
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _ProfileCard extends ConsumerStatefulWidget {
  const _ProfileCard({required this.admin});

  final AppUser? admin;

  @override
  ConsumerState<_ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends ConsumerState<_ProfileCard> {
  late TextEditingController _name;
  Uint8List? _imageBytes;
  String? _imageFilename;
  String? _imageUrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.admin?.fullName ?? '');
    _imageUrl =
        (widget.admin?.photoUrl.isEmpty ?? true) ? null : widget.admin!.photoUrl;
  }

  @override
  void didUpdateWidget(covariant _ProfileCard old) {
    super.didUpdateWidget(old);
    if (old.admin?.id != widget.admin?.id) {
      _name.text = widget.admin?.fullName ?? '';
      _imageUrl =
          (widget.admin?.photoUrl.isEmpty ?? true) ? null : widget.admin!.photoUrl;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      String? imageUrl = _imageUrl;
      if (_imageBytes != null) {
        imageUrl = (await ref.read(storageServiceProvider).uploadBytes(
              bytes: _imageBytes!,
              folder: 'admins',
              filename: _imageFilename ?? 'avatar.png',
            ))
            .downloadUrl;
      }
      await ref.read(authServiceProvider).updateProfile(
            displayName: _name.text.trim(),
            photoUrl: imageUrl,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('settings.profile_updated'.tr())),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'settings.update_failed'.tr(namedArgs: {'error': '$e'}),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'settings.profile_title'.tr(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 180,
                child: ImagePickerField(
                  label: 'settings.avatar'.tr(),
                  imageUrl: _imageUrl,
                  bytes: _imageBytes,
                  height: 150,
                  onChanged: (bytes, filename) => setState(() {
                    _imageBytes = bytes;
                    _imageFilename = filename;
                    if (bytes == null) _imageUrl = null;
                  }),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('settings.full_name'.tr()),
                    TextFormField(
                      controller: _name,
                      decoration: InputDecoration(
                        hintText: 'settings.name_hint'.tr(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _label('settings.email'.tr()),
                    TextFormField(
                      initialValue: widget.admin?.email ?? '',
                      readOnly: true,
                      decoration: InputDecoration(
                        hintText: 'login.email_hint'.tr(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'settings.email_readonly'.tr(),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerRight,
            child: GradientButton(
              label: 'settings.save_profile'.tr(),
              icon: Icons.save_rounded,
              loading: _saving,
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.textSecondary,
          ),
        ),
      );
}

class _SecurityCard extends ConsumerStatefulWidget {
  const _SecurityCard();

  @override
  ConsumerState<_SecurityCard> createState() => _SecurityCardState();
}

class _SecurityCardState extends ConsumerState<_SecurityCard> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  String? _error;
  bool _passwordOk = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _change() async {
    setState(() {
      _error = null;
      _passwordOk = false;
    });
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(authServiceProvider).updatePassword(
            currentPassword: _current.text,
            newPassword: _next.text,
          );
      _current.clear();
      _next.clear();
      _confirm.clear();
      setState(() {
        _passwordOk = true;
        _error = null;
      });
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? 'settings.password_fail'.tr());
    } catch (e) {
      setState(() => _error = 'settings.password_fail'.tr());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'settings.security_title'.tr(),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'settings.security_sub'.tr(),
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            _label('settings.current_password'.tr()),
            TextFormField(
              controller: _current,
              obscureText: true,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'common.required'.tr() : null,
            ),
            const SizedBox(height: 12),
            _label('settings.new_password'.tr()),
            TextFormField(
              controller: _next,
              obscureText: true,
              validator: (v) {
                if (v == null || v.length < 6) {
                  return 'login.val_password_short'.tr();
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            _label('settings.confirm_password'.tr()),
            TextFormField(
              controller: _confirm,
              obscureText: true,
              validator: (v) {
                if (v != _next.text) {
                  return 'settings.val_password_match'.tr();
                }
                return null;
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
            if (_passwordOk) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'settings.password_ok'.tr(),
                  style: const TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: GradientButton(
                label: 'settings.update_password'.tr(),
                icon: Icons.lock_reset_rounded,
                loading: _saving,
                onPressed: _change,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.textSecondary,
          ),
        ),
      );
}

class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final lang = context.locale.languageCode;
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'settings.appearance_title'.tr(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'settings.appearance_sub'.tr(),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _ThemeOption(
                  selected: mode == ThemeMode.light,
                  icon: Icons.light_mode_rounded,
                  label: 'settings.theme_light'.tr(),
                  onTap: () =>
                      ref.read(themeModeProvider.notifier).set(ThemeMode.light),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ThemeOption(
                  selected: mode == ThemeMode.dark,
                  icon: Icons.dark_mode_rounded,
                  label: 'settings.theme_dark'.tr(),
                  onTap: () =>
                      ref.read(themeModeProvider.notifier).set(ThemeMode.dark),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ThemeOption(
                  selected: mode == ThemeMode.system,
                  icon: Icons.devices_rounded,
                  label: 'settings.theme_system'.tr(),
                  onTap: () =>
                      ref.read(themeModeProvider.notifier).set(ThemeMode.system),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            'settings.accent_title'.tr(),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'settings.accent_sub'.tr(),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          const _AccentOption(),
          const SizedBox(height: 22),
          Text(
            'settings.language_title'.tr(),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'settings.language_sub'.tr(),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _LanguageOption(
                  selected: lang == 'uz',
                  flag: '🇺🇿',
                  code: 'UZ',
                  labelKey: 'settings.lang_uz',
                  onTap: () async {
                    await context.setLocale(const Locale('uz'));
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LanguageOption(
                  selected: lang == 'ru',
                  flag: '🇷🇺',
                  code: 'RU',
                  labelKey: 'settings.lang_ru',
                  onTap: () async {
                    await context.setLocale(const Locale('ru'));
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _LanguageOption(
                  selected: lang == 'en',
                  flag: '🇺🇸',
                  code: 'EN',
                  labelKey: 'settings.lang_en',
                  onTap: () async {
                    await context.setLocale(const Locale('en'));
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: selected ? context.accentGradient : null,
          color: selected ? null : AppColors.creamDeep,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected
                  ? Colors.white
                  : Theme.of(context).colorScheme.onSurface,
              size: 22,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccentOption extends StatelessWidget {
  const _AccentOption();

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
      decoration: BoxDecoration(
        gradient: context.accentGradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: .3),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .22),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: .45)),
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'settings.accent_red'.tr(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'settings.accent_active'.tr(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .88),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.selected,
    required this.flag,
    required this.code,
    required this.labelKey,
    required this.onTap,
  });

  final bool selected;
  final String flag;
  final String code;
  final String labelKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          gradient: selected ? context.accentGradient : null,
          color: selected ? null : AppColors.creamDeep,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(flag, style: const TextStyle(fontSize: 22, height: 1.1)),
            const SizedBox(height: 6),
            Text(
              code,
              style: TextStyle(
                color: selected
                    ? Colors.white
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w900,
                fontSize: 13,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              labelKey.tr(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected
                    ? Colors.white.withValues(alpha: 0.92)
                    : AppColors.textMuted,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationsCard extends ConsumerWidget {
  const _NotificationsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(sharedPreferencesProvider);

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'settings.notifications_title'.tr(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'settings.notifications_sub'.tr(),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 8),
          _NotificationToggle(
            label: 'settings.notify_orders'.tr(),
            description: 'settings.notify_orders_sub'.tr(),
            prefKey: _notificationKeyOrders,
            defaultValue: true,
          ),
          _NotificationToggle(
            label: 'settings.notify_stock'.tr(),
            description: 'settings.notify_stock_sub'.tr(),
            prefKey: _notificationKeyProducts,
            defaultValue: true,
          ),
          _NotificationToggle(
            label: 'settings.notify_analytics'.tr(),
            description: 'settings.notify_analytics_sub'.tr(),
            prefKey: _notificationKeyAnalytics,
            defaultValue: false,
          ),
          const SizedBox(height: 4),
          Text(
            'settings.last_saved'.tr(namedArgs: {
              'time': prefs.getString('updated_at') ?? 'common.emdash'.tr(),
            }),
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _NotificationToggle extends ConsumerStatefulWidget {
  const _NotificationToggle({
    required this.label,
    required this.description,
    required this.prefKey,
    required this.defaultValue,
  });

  final String label;
  final String description;
  final String prefKey;
  final bool defaultValue;

  @override
  ConsumerState<_NotificationToggle> createState() =>
      _NotificationToggleState();
}

class _NotificationToggleState extends ConsumerState<_NotificationToggle> {
  late bool _value;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _value = prefs.getBool(widget.prefKey) ?? widget.defaultValue;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.description,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _value,
            activeThumbColor: Colors.white,
            activeTrackColor: Theme.of(context).colorScheme.primary,
            onChanged: (v) {
              setState(() => _value = v);
              final prefs = ref.read(sharedPreferencesProvider);
              prefs.setBool(widget.prefKey, v);
              prefs.setString('updated_at', DateTime.now().toIso8601String());
            },
          ),
        ],
      ),
    );
  }
}

class _FirebaseCard extends StatelessWidget {
  const _FirebaseCard();

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'settings.firebase_title'.tr(),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'settings.firebase_sub'.tr(),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          _kv('settings.kv_project_id'.tr(), 'gelion-d57cd'),
          _kv('settings.kv_auth_domain'.tr(), 'gelion-d57cd.firebaseapp.com'),
          _kv('settings.kv_storage'.tr(), 'gelion-d57cd.firebasestorage.app'),
          _kv('settings.kv_app_id'.tr(), '1:695847730782:web:732dc0cf461fda0289becf'),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                k,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: SelectableText(
                v,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
}
