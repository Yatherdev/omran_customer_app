import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth_strings.dart';
import '../../../widgets/app_icons.dart';
import '../../../core/theme/theme.dart';
import '../../../data/auth_error_map.dart';
import '../../../data/auth_repository.dart';
import '../../../widgets/app_button.dart';
import '../../../widgets/app_field.dart';
import 'account_scaffold.dart';
import '../../../widgets/omran_dialogs.dart';
import '../../../l10n/app_localizations.dart';

/// تغيير كلمة السر من جوه الحساب.
///
/// نفس حقول وزراير التطبيق من غير أي شكل جديد: العميل بيكتب كلمته الحالية
/// (بنعيد تسجيل الدخول بيها للتأكيد قبل أي تغيير) وبعدها الجديدة مرتين.
/// بعد الحفظ بيرجع لـ«حسابي» على طول.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirm = TextEditingController();
  String? _currentError;
  String? _newError;
  String? _confirmError;
  String? _error;
  bool _loading = false;

  /// نفس قاعدة شاشة إعادة تعيين كلمة السر بالظبط.
  static bool _rule(String p) =>
      p.length >= 8 &&
      p.contains(RegExp('[A-Z]')) &&
      p.contains(RegExp('[0-9]'));

  @override
  void dispose() {
    _current.dispose();
    _newPassword.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool _validate() {
    final current = _current.text;
    final next = _newPassword.text;
    final confirm = _confirm.text;
    setState(() {
      _error = null;
      _currentError = current.isEmpty ? AppLocalizations.of(context).authVPasswordEmpty : null;
      if (next.isEmpty) {
        _newError = AppLocalizations.of(context).authVPasswordChoose;
      } else if (next.length < 8) {
        _newError = AppLocalizations.of(context).authVPasswordShort;
      } else if (!_rule(next)) {
        _newError = AppLocalizations.of(context).authVPasswordWeak;
      } else if (next == current) {
        _newError = AuthStrings.eSamePassword;
      } else {
        _newError = null;
      }
      if (confirm.isEmpty) {
        _confirmError = AppLocalizations.of(context).authVConfirmEmpty;
      } else if (confirm != next) {
        _confirmError = AppLocalizations.of(context).authVPasswordsDiffer;
      } else {
        _confirmError = null;
      }
    });
    return _currentError == null &&
        _newError == null &&
        _confirmError == null;
  }

  Future<void> _save() async {
    if (_loading) return;
    if (!_validate()) return;
    final repo = ref.read(authRepositoryProvider);
    final email = repo.currentUserEmail ?? '';
    if (email.isEmpty) {
      setState(() => _error = AuthStrings.eSessionEnded);
      return;
    }
    setState(() => _loading = true);
    try {
      await repo.changePassword(
        email: email,
        currentPassword: _current.text,
        newPassword: _newPassword.text,
      );
      if (!mounted) return;
      Navigator.maybePop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = mapAuthError(e, l10n: AppLocalizations.of(context)).message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AccountScaffold(
      title: AppLocalizations.of(context).authResetTitle,
      bottom: Padding(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        child: AppButton(
          label: AppLocalizations.of(context).authSavePasswordButton,
          loading: _loading,
          onPressed: _save,
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(AppSpace.screenPadding),
        children: [
          if (_error != null) ...[
            OmranBanner(
              message: _error!,
              tone: OmranBannerTone.danger,
              iconPaths: OmranIcons.alert,
            ),
            const SizedBox(height: AppSpace.x4),
          ],
          AccountCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _current,
                  label: AppLocalizations.of(context).authPasswordLabel,
                  errorText: _currentError,
                  obscureText: true,
                  enabled: !_loading,
                  prefixIcon: Icons.lock_outline_rounded,
                  autofillHints: const <String>[AutofillHints.password],
                  onChanged: (_) => setState(() => _currentError = null),
                ),
                const SizedBox(height: AppSpace.x4),
                AppTextField(
                  controller: _newPassword,
                  label: AppLocalizations.of(context).authNewPasswordLabel,
                  helperText: AppLocalizations.of(context).authPasswordRule,
                  errorText: _newError,
                  obscureText: true,
                  enabled: !_loading,
                  prefixIcon: Icons.lock_outline_rounded,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  onChanged: (_) => setState(() => _newError = null),
                ),
                const SizedBox(height: AppSpace.x4),
                AppTextField(
                  controller: _confirm,
                  label: AppLocalizations.of(context).authConfirmPasswordLabel,
                  errorText: _confirmError,
                  obscureText: true,
                  enabled: !_loading,
                  prefixIcon: Icons.lock_outline_rounded,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  onChanged: (_) => setState(() => _confirmError = null),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
