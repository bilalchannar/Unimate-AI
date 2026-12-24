import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../l10n/tr.dart';
import '../routes/app_routes.dart';
import '../services/account_service.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';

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
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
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
          const SizedBox(height: 32),
          Text(
            tr('Set a new password'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 24),
          if (askCurrent) ...[
            TextField(
              controller: current,
              maxLength: 128,
              obscureText: true,
              decoration: InputDecoration(
                labelText: tr('Current password'),
                helperText: tr(
                  'Forgot it? Log out and choose “Forgot password?”.',
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: password,
            maxLength: 128,
            obscureText: true,
            decoration: InputDecoration(labelText: tr('New password')),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: confirm,
            maxLength: 128,
            obscureText: true,
            decoration: InputDecoration(labelText: tr('Confirm password')),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? tr('Saving...') : tr('Update password')),
          ),
        ],
      ),
    ),
  );
}
