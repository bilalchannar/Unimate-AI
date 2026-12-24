import '../l10n/tr.dart';
import '../widgets/auth_tabs.dart';
import '../widgets/custom_button.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';
import '../widgets/auth_header.dart';
import 'draft.dart' if (dart.library.js_interop) 'draft_web.dart';

class AuthForm extends StatefulWidget {
  const AuthForm(this.signup, {super.key});
  final bool signup;
  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final auth = AuthController();
  final form = GlobalKey<FormState>();
  final fields = List.generate(5, (_) => TextEditingController());
  final hidden = [true, true];
  bool limited = false;
  bool get up => widget.signup;
  String? degree, semester, message, pending;
  bool agreed = false, busy = false, google = false, submitted = false;
  int wait = 0;
  static final deadlines = <String, DateTime>{};
  Timer? timer;
  static const degrees = [
    'BS Computer Science',
    'BS Software Engineering',
    'BS Information Technology',
    'BS Electrical Engineering',
    'MS Computer Science',
    'MS Software Engineering',
    'PhD',
    'Other',
  ];
  final semesters = [
    '1st Semester',
    '2nd Semester',
    '3rd Semester',
    for (int i = 4; i <= 8; i++)
      '$i'
          'th Semester',
  ];
  @override
  void initState() {
    super.initState();
    if (Uri.base.queryParameters.containsKey('error') ||
        Uri.base.fragment.contains('error=')) {
      message = Uri.base.toString().contains('Unable+to+exchange')
          ? tr(
              'Google sign-in failed. Supabase could not exchange the Google authorization code.',
            )
          : tr('Sign-in link failed or was cancelled. Please try again.');
    }
    if (up) {
      final raw = takeDraft();
      if (raw != null) {
        final data = jsonDecode(raw) as List;
        fields[0].text = data[0];
        fields[1].text = data[1];
        fields[4].text = data[2];
        degree = data[3];
        semester = data[4];
        agreed = data[5];
      }
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    for (final c in fields) {
      c.dispose();
    }
    super.dispose();
  }

  void cooldown([int seconds = 60]) {
    timer?.cancel();
    final until = DateTime.now().add(Duration(seconds: seconds));
    deadlines[pending!.toLowerCase()] = until;
    wait = seconds;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => wait--);
      if (wait <= 0) {
        t.cancel();
      }
    });
  }

  /// Messages come in English from the controller. The waiting time in them
  /// also starts the countdown, so they are translated only when shown.
  String shown(String message) {
    final seconds = RegExp(r'^Please wait (\d+) seconds before retrying\.$')
        .firstMatch(message)?[1];
    return seconds == null
        ? tr(message)
        : tr('Please wait {n} seconds before retrying.', {'n': seconds});
  }

  String? emailError(String value) => value.trim().isEmpty
      ? tr('Email is required.')
      : auth.isValidEmail(value)
      ? null
      : tr('Enter a valid email address.');
  Future<void> submit({bool oauth = false}) async {
    if (busy || (!oauth && limited && wait > 0)) return;
    setState(() {
      message = null;
      submitted = !oauth;
    });
    if (!oauth && !form.currentState!.validate()) return;
    if (up && !agreed) {
      setState(
        () => message = tr(
          'Please accept the Terms of Service and Privacy Policy.',
        ),
      );
      return;
    }
    final email = fields[1].text.trim();
    if (oauth && up) {
      saveDraft(
        jsonEncode([
          fields[0].text,
          email,
          fields[4].text,
          degree,
          semester,
          agreed,
        ]),
      );
    }
    setState(() {
      busy = true;
      google = oauth;
    });
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final error = oauth
        ? await auth.signInWithGoogle()
        : up
        ? await auth.signUp(
            fullName: fields[0].text,
            email: email,
            password: fields[2].text,
            university: fields[4].text,
            degreeProgram: degree!,
            currentSemester: semester!,
          )
        : await auth.signIn(email, fields[2].text);
    if (!mounted) return;
    setState(() {
      busy = false;
      message = error;
      limited = false;
      if (error?.startsWith('Check your inbox') == true) {
        pending = email;
        cooldown();
      }
      if (error?.startsWith('Confirm your email') == true) {
        pending = email;
        final until = deadlines[email.toLowerCase()];
        if (until != null && until.isAfter(DateTime.now())) {
          cooldown(
            (until.difference(DateTime.now()).inMilliseconds / 1000).ceil(),
          );
        }
      }
      if (up && error?.contains('seconds') == true) {
        limited = true;
        pending = email;
        cooldown(
          int.tryParse(RegExp(r'(\d+) seconds').firstMatch(error!)?[1] ?? '') ??
              60,
        );
        message =
            '${shown(error)} ${tr('If already registered, sign in or reset your password.')}';
      }
    });
    if (error == null && auth.currentUser != null) {
      context.go(
        auth.isProfileCompleted ? AppRoutes.dashboard : AppRoutes.profileSetup,
      );
    }
  }

  Future<void> resend() async {
    if (busy || wait > 0) return;
    setState(() {
      busy = true;
      google = false;
    });
    final error = await auth.resendConfirmation(pending!);
    if (!mounted) return;
    setState(() {
      busy = false;
      message = error ?? tr('Confirmation email sent.');
      cooldown(
        int.tryParse(
              RegExp(r'(\d+) seconds').firstMatch(error ?? '')?[1] ?? '',
            ) ??
            60,
      );
    });
  }

  Future<void> reset() async {
    String email = fields[1].text;
    String? error;
    bool sending = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) {
          Future<void> send() async {
            if (sending) return;
            refresh(() {
              error = emailError(email);
              sending = error == null;
            });
            if (!sending) return;
            final result = await auth.resetPassword(email);
            if (!ctx.mounted) return;
            if (result == null) {
              Navigator.pop(ctx);
              setState(
                () => message = tr(
                  'Password reset email requested. Check your inbox.',
                ),
              );
            } else {
              refresh(() {
                sending = false;
                error = result;
              });
            }
          }

          return AlertDialog(
            scrollable: true,
            title: Text(tr('Reset password')),
            content: TextFormField(
              initialValue: email,
              maxLength: 254,
              enabled: !sending,
              keyboardType: TextInputType.emailAddress,
              onChanged: (v) => refresh(() {
                email = v;
                error = null;
              }),
              onFieldSubmitted: (_) => send(),
              decoration: InputDecoration(
                labelText: tr('Email address'),
                errorText: error == null ? null : shown(error!),
                errorMaxLines: 6,
                counterText: '',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(tr('Cancel')),
              ),
              TextButton(
                onPressed: sending ? null : send,
                child: Text(sending ? tr('Sending…') : tr('Send email')),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget legal(bool privacy) {
    final title = privacy ? tr('Privacy Policy') : tr('Terms of Service');
    return TextButton(
      onPressed: () => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: Text(title),
          content: SelectableText(
            privacy
                ? tr(
                    'UniMate uses Supabase to authenticate you and store your profile, course records and uploaded materials. Google sign-in shares account details such as your name and email.\n\nStudy prompts and selected content may be sent to the AI provider to generate answers. Avoid sensitive personal information. Your session stays on this device until you sign out or it expires.\n\nYou can edit your profile in the app. Contact the project administrator for access or deletion requests.',
                  )
                : tr(
                    'Use your own account and protect your credentials. Upload only materials you have permission to use. Do not attempt to access another student’s records or disrupt the service.\n\nFollow your university’s academic integrity rules. Check AI answers, grade estimates and deadlines against official sources before relying on them.\n\nKeep backups of important files. You may stop using UniMate at any time.',
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(tr('Close')),
            ),
          ],
        ),
      ),
      child: Text(title),
    );
  }

  Widget field(int i, String label, String hint, int limit) {
    final secret = i == 2 || i == 3;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: themeLabel(context)),
          const SizedBox(height: 8),
          TextFormField(
            controller: fields[i],
            maxLength: limit,
            enabled: !busy,
            obscureText: secret && hidden[i - 2],
            keyboardType: i == 1
                ? TextInputType.emailAddress
                : TextInputType.text,
            textInputAction: secret || i == 4
                ? TextInputAction.done
                : TextInputAction.next,
            onFieldSubmitted: secret || i == 4 ? (_) => submit() : null,
            onChanged: (_) {
              if (message != null || i == 1) {
                setState(() {
                  message = null;
                  if (i == 1) {
                    limited = false;
                    pending = null;
                    timer?.cancel();
                    wait = 0;
                  }
                });
              }
            },
            validator: (s) {
              final v = s ?? '';
              if (i == 1) return emailError(v);
              if (v.trim().isEmpty) {
                return tr('{field} is required.', {'field': label});
              }
              if (i == 2 && v.length < 8) {
                return tr('Use at least 8 characters.');
              }
              if (i == 3 && v != fields[2].text) {
                return tr('Passwords do not match.');
              }
              return null;
            },
            decoration: InputDecoration(
              prefixIcon: Icon(
                [
                  Icons.person_outline,
                  Icons.mail_outline,
                  Icons.lock_outline,
                  Icons.lock_outline,
                  Icons.account_balance_outlined,
                ][i],
              ),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              hintText: hint,
              counterText: '',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: secret
                  ? IconButton(
                      tooltip: hidden[i - 2]
                          ? tr('Show password')
                          : tr('Hide password'),
                      onPressed: () =>
                          setState(() => hidden[i - 2] = !hidden[i - 2]),
                      icon: Icon(
                        hidden[i - 2]
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  TextStyle? themeLabel(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontWeight: FontWeight.w600);
  Widget select(
    String label,
    List<String> options,
    String? selected,
    ValueChanged<String?> change,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: selected,
      decoration: InputDecoration(labelText: '$label *'),
      items: [
        for (final v in options)
          DropdownMenuItem(
            value: v,
            child: Text(trOption(v), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: change,
      validator: (v) =>
          v == null ? tr('Select {field}.', {'field': label}) : null,
    ),
  );
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.brightness == Brightness.dark
        ? Colors.white70
        : const Color(0xff475569);
    final pendingSignup = up && pending != null && !limited;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                elevation: 0,
                color: theme.scaffoldBackgroundColor,
                shape: const RoundedRectangleBorder(),
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Theme(
                    data: theme.copyWith(
                      visualDensity: VisualDensity.standard,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      textButtonTheme: TextButtonThemeData(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                      ),
                      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
                        hintStyle: TextStyle(color: muted),
                        labelStyle: TextStyle(color: muted),
                      ),
                    ),
                    child: Form(
                      key: form,
                      autovalidateMode: submitted
                          ? AutovalidateMode.always
                          : AutovalidateMode.disabled,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const AuthHeader(),
                          const SizedBox(height: 20),
                          Text(
                            pendingSignup
                                ? tr('Confirm your email')
                                : up
                                ? tr('Create your account')
                                : tr('Welcome back'),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            up
                                ? tr(
                                    'Start your academic journey with UniMate.',
                                  )
                                : tr(
                                    'Your academic companion is ready when you are.',
                                  ),
                            style: TextStyle(color: muted),
                          ),
                          const SizedBox(height: 16),
                          IgnorePointer(
                            ignoring: busy,
                            child: AuthTabs(selectedSignIn: !up),
                          ),
                          const SizedBox(height: 24),
                          if (!pendingSignup) ...[
                            if (up)
                              field(
                                0,
                                tr('Full name'),
                                tr('Your full name'),
                                100,
                              ),
                            field(
                              1,
                              tr('Email address'),
                              tr('you@example.com'),
                              254,
                            ),
                            field(
                              2,
                              tr('Password'),
                              tr('At least 8 characters'),
                              128,
                            ),
                            if (up) ...[
                              field(
                                3,
                                tr('Confirm password'),
                                tr('Enter your password again'),
                                128,
                              ),
                              field(
                                4,
                                tr('University name'),
                                tr('Your university'),
                                160,
                              ),
                              select(
                                tr('Degree programme'),
                                degrees,
                                degree,
                                (v) => degree = v,
                              ),
                              select(
                                tr('Current semester'),
                                semesters,
                                semester,
                                (v) => semester = v,
                              ),
                              Row(
                                children: [
                                  Checkbox(
                                    semanticLabel: tr(
                                      'I agree to the Terms of Service and Privacy Policy',
                                    ),
                                    value: agreed,
                                    onChanged: (v) => setState(() {
                                      agreed = v ?? false;
                                      message = null;
                                    }),
                                  ),
                                  Expanded(
                                    child: Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(tr('I agree to the')),
                                        legal(false),
                                        Text(tr('and')),
                                        legal(true),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ] else
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton(
                                  onPressed: reset,
                                  child: Text(tr('Forgot password?')),
                                ),
                              ),
                          ],
                          if (message != null)
                            Semantics(
                              liveRegion: true,
                              child: Container(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                padding: const EdgeInsets.all(8),
                                child: Row(
                                  children: [
                                    Expanded(child: Text(shown(message!))),
                                    IconButton(
                                      tooltip: tr('Dismiss'),
                                      onPressed: () =>
                                          setState(() => message = null),
                                      icon: const Icon(Icons.close),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (pending != null && !limited)
                            TextButton(
                              onPressed: wait > 0 || busy ? null : resend,
                              child: Text(
                                '${tr('Resend confirmation email')}${wait > 0 ? ' ($wait s)' : ''}',
                              ),
                            ),
                          if (!pendingSignup) ...[
                            const SizedBox(height: 12),
                            CustomButton(
                              label: limited && wait > 0
                                  ? tr('Retry in {n} s', {'n': wait})
                                  : up
                                  ? tr('Create Account')
                                  : tr('Sign in'),
                              isLoading: busy && !google,
                              onPressed: busy ? null : () => submit(),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              child: Row(
                                children: [
                                  const Expanded(child: Divider()),
                                  Text(
                                    tr('   or continue with   '),
                                    style: TextStyle(color: muted),
                                  ),
                                  const Expanded(child: Divider()),
                                ],
                              ),
                            ),
                            CustomButton(
                              label: tr('Continue with Google'),
                              showGoogleLogo: true,
                              isOutlined: true,
                              isLoading: busy && google,
                              onPressed: busy
                                  ? null
                                  : () => submit(oauth: true),
                            ),
                            const SizedBox(height: 32),
                            if (!up) ...[
                              Text(
                                tr('By continuing, you agree to our'),
                                textAlign: TextAlign.center,
                              ),
                              Wrap(
                                alignment: WrapAlignment.center,
                                children: [legal(false), legal(true)],
                              ),
                            ],
                          ],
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
    );
  }
}
