import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/tr.dart';
import '../routes/app_routes.dart';
import '../services/account_service.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';
import '../widgets/custom_button.dart';
import '../widgets/icon_badge.dart';
import '../theme/app_palette.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});
  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordState();
}

class _ResetPasswordState extends State<ResetPasswordScreen> {
  final account = AccountService();
  late final askCurrent = account.needsCurrentPassword;
  late final recovering = AccountService.passwordRecovery;
  final current = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  bool busy = false;
  bool _hidden = true;
  @override
  void dispose() {
    AccountService.passwordRecovery = false;
    current.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (askCurrent && current.text.isEmpty) {
      showNotice(context, 'Enter your current password.');
      return;
    }
    if (password.text.trim().isEmpty || password.text.length < 8) {
      showNotice(context, 'Use at least eight characters.');
      return;
    }
    if (password.text != confirm.text) {
      showNotice(context, 'Passwords do not match.');
      return;
    }
    setState(() => busy = true);
    try {
      await account.changePassword(
        password.text,
        current: askCurrent ? current.text : null,
      );
      if (!mounted) return;
      showNotice(context, 'Password updated.', success: true);
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
    } on AuthException catch (e) {
      if (mounted) {
        showNotice(context, switch (e.code) {
          'same_password' => tr('Choose a different password.'),
          'invalid_credentials' => tr('Your current password is incorrect.'),
          'weak_password' => tr('Choose a stronger password.'),
          _ =>
            recovering
                ? tr('Request a fresh reset link and try again.')
                : tr('Could not update your password. Please try again.'),
        });
      }
    } catch (_) {
      if (mounted) {
        showNotice(
          context,
          'Could not update your password. Check your connection.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppPalette.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Row(
                  children: [
                    if (!recovering)
                      IconButton(
                        tooltip: tr('Back'),
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go(AppRoutes.settings),
                        icon: const Icon(Icons.arrow_back),
                      ),
                    const UniMateLogo(),
                  ],
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const IconBadge(Icons.lock_reset_rounded, size: 54),
                      const SizedBox(height: 16),
                      Text(
                        tr('Set a new password'),
                        style: TextStyle(
                          color: colors.text,
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr('Use at least 8 characters.'),
                        style: TextStyle(
                          color: colors.secondaryText,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 22),
                      if (askCurrent) ...[
                        _field(
                          current,
                          tr('Current password'),
                          helper: tr(
                            'Forgot it? Log out and choose “Forgot password?”.',
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      _field(password, tr('New password')),
                      const SizedBox(height: 16),
                      _field(confirm, tr('Confirm password')),
                      const SizedBox(height: 22),
                      CustomButton(
                        label: tr('Update password'),
                        isLoading: busy,
                        onPressed: save,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? helper,
  }) => TextField(
    controller: controller,
    maxLength: 128,
    obscureText: _hidden,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 3,
      counterText: '',
      prefixIcon: const Icon(Icons.lock_outline, size: 20),
      suffixIcon: IconButton(
        tooltip: _hidden ? tr('Show password') : tr('Hide password'),
        onPressed: () => setState(() => _hidden = !_hidden),
        icon: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 20,
        ),
      ),
    ),
  );
}
