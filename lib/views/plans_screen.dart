import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/tr.dart';
import '../models/student_plan.dart';
import '../routes/app_routes.dart';
import '../services/plan_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/app_notice.dart';
import '../widgets/custom_button.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/icon_label.dart';
import '../widgets/unimate_logo.dart';

/// The student's plan, what is used of it, and the plans to choose from.
class PlansScreen extends StatefulWidget {
  const PlansScreen({
    this.payment,
    this.service = const PlanService(),
    super.key,
  });

  /// Set to "done" or "cancelled" after the payment page.
  final String? payment;
  final PlanService service;

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> with WidgetsBindingObserver {
  AppPalette get _colors => AppPalette.of(context);
  StudentPlan? _plan;
  ({bool available, bool isTest})? _payments;
  bool _loading = true;
  bool _failed = false;
  bool _checking = false;
  bool _waiting = false;
  bool _semester = false;

  /// The plan whose payment page is being opened.
  String? _opening;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void didUpdateWidget(PlansScreen old) {
    super.didUpdateWidget(old);
    if (widget.payment != old.payment && widget.payment == 'done') _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The student may be back from the payment page in the browser.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waiting) _check();
  }

  Future<void> _start() async {
    await _load();
    if (!mounted || _failed || _plan == null) return;
    try {
      final payments = await widget.service.payments();
      if (!mounted) return;
      setState(() => _payments = payments);
      if (!payments.available) return;
      if (widget.payment == 'done') {
        await _check();
      } else {
        // A payment of an earlier visit may have arrived in the meantime.
        await _confirm();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _payments = (available: false, isTest: false));
      }
    }
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = _plan == null;
        _failed = false;
      });
    }
    try {
      final plan = await widget.service.load();
      if (mounted) setState(() => _plan = plan);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
    if (mounted) setState(() => _loading = false);
  }

  /// True when a payment has arrived and its plan is active.
  Future<bool> _confirm() async {
    final started = await widget.service.confirm();
    if (started == null || !mounted) return false;
    _waiting = false;
    await _load();
    if (mounted) {
      showNotice(
        context,
        'Payment received. Your new plan is active.',
        success: true,
      );
    }
    return true;
  }

  /// Safepay can need a moment, so this asks a few times.
  Future<void> _check() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _waiting = true;
    });
    try {
      for (var attempt = 0; attempt < 5; attempt++) {
        if (attempt > 0) {
          await Future<void>.delayed(const Duration(seconds: 3));
        }
        if (!mounted || await _confirm()) return;
      }
    } catch (error) {
      if (mounted) {
        showNotice(
          context,
          error is StateError
              ? error.message
              : 'The payment could not be checked. Try again shortly.',
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _buy(PlanOffer offer) async {
    if (_opening != null) return;
    setState(() => _opening = offer.id);
    try {
      final page = await widget.service.checkout(
        offer,
        months: _semester ? 5 : 1,
        isWeb: kIsWeb,
      );
      final opened = await launchUrl(
        page,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_self',
      );
      if (!opened) {
        throw StateError(
          'The payment page could not be opened. Try again shortly.',
        );
      }
      if (mounted) setState(() => _waiting = true);
    } catch (error) {
      if (!mounted) return;
      showNotice(
        context,
        error is StateError
            ? error.message
            : 'The payment page could not be opened. Try again shortly.',
      );
      // The answer may be that an earlier payment has started a plan.
      await _load();
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    return Scaffold(
      backgroundColor: _colors.background,
      body: BrandedArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: tr('Back'),
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.settings),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Text(
                      tr('YOUR PLAN'),
                      style: TextStyle(
                        color: _colors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: trSpacing(1.2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  tr('Plans'),
                  style: TextStyle(
                    color: _colors.text,
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tr('Your courses, planner and reminders stay free.'),
                  style: TextStyle(color: _colors.secondaryText, fontSize: 13),
                ),
                const SizedBox(height: 16),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_failed && plan == null)
                  EmptyStateWidget.failed(
                    message: tr(
                      'Your plan could not be loaded. Check your connection and try again.',
                    ),
                    onRetry: _start,
                  )
                else if (plan == null)
                  EmptyStateWidget(
                    icon: Icons.workspace_premium_outlined,
                    message: tr(
                      'Plans are not available yet. Everything in UniMate is open to you.',
                    ),
                  )
                else ...[
                  if (_waiting) ...[
                    _paymentStatus(),
                    const SizedBox(height: 14),
                  ],
                  _current(plan),
                  const SizedBox(height: 20),
                  _periodSelector(plan),
                  const SizedBox(height: 14),
                  _paymentNote(),
                  for (final offer in plan.offers) _offerCard(plan, offer),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'You pay once for the chosen time. Nothing renews by itself, and your files, notes and quizzes stay when a plan ends.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _colors.secondaryText,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _paymentStatus() => _box(
    Row(
      children: [
        if (_checking)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          )
        else
          Icon(Icons.hourglass_empty_rounded, color: _colors.primary, size: 21),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            _checking
                ? tr('Checking your payment…')
                : tr('Your payment has not arrived yet.'),
            style: TextStyle(color: _colors.text, fontSize: 13.5),
          ),
        ),
        if (!_checking)
          TextButton(onPressed: _check, child: Text(tr('Check again'))),
      ],
    ),
  );

  Widget _paymentNote() {
    final payments = _payments;
    if (payments == null || (payments.available && !payments.isTest)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: IconLabel(
        payments.available
            ? tr('Test mode. Pay with a test card, no real money is taken.')
            : tr('Plans cannot be bought here at the moment.'),
        icon: payments.available
            ? Icons.science_outlined
            : Icons.info_outline_rounded,
        iconSize: 16,
        iconColor: _colors.primary,
        style: TextStyle(color: _colors.secondaryText, fontSize: 12.5),
      ),
    );
  }

  Widget _current(StudentPlan plan) {
    const white = Colors.white;
    final endsAt = plan.endsAt;
    Widget bar(String label, int used, int limit, {String? text}) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(color: white, fontSize: 12.5),
                ),
              ),
              Text(
                text ?? tr('{used} of {limit}', {'used': used, 'limit': limit}),
                style: const TextStyle(
                  color: white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          LinearProgressIndicator(
            value: (used / limit).clamp(0, 1),
            minHeight: 6,
            borderRadius: BorderRadius.circular(4),
            color: white,
            backgroundColor: white.withValues(alpha: .25),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_outlined, color: white),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  tr('You are on {plan}', {'plan': plan.offer.name}),
                  style: const TextStyle(
                    color: white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            endsAt == null
                ? tr('Limits start again on {date}.', {
                    'date': trDate('MMM d', plan.periodEnds),
                  })
                : tr('Active until {date}. Limits start again on {next}.', {
                    'date': trDate('MMM d, y', endsAt),
                    'next': trDate('MMM d', plan.periodEnds),
                  }),
            style: const TextStyle(color: Color(0xFFE4E2FF), fontSize: 12.5),
          ),
          for (final (kind, label) in [
            ('tutor', tr('AI Tutor questions')),
            ('materials', tr('AI notes, summaries and quizzes')),
            ('study_plans', tr('AI study plans')),
            ('reports', tr('Weekly reports')),
          ])
            if (plan.offer.limits[kind]! > 0)
              bar(label, plan.used(kind), plan.offer.limits[kind]!),
          bar(
            tr('File space'),
            plan.storageUsed,
            plan.offer.storageBytes,
            text: tr('{used} of {limit}', {
              'used': _size(plan.storageUsed),
              'limit': _size(plan.offer.storageBytes),
            }),
          ),
        ],
      ),
    );
  }

  Widget _periodSelector(StudentPlan plan) {
    final saving = plan.offers
        .map((offer) => offer.saving)
        .reduce((a, b) => a > b ? a : b);
    Widget option(bool semester, String label) {
      final selected = _semester == semester;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: InkWell(
            onTap: () => setState(() => _semester = semester),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
              decoration: BoxDecoration(
                color: selected ? _colors.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? _colors.primary : _colors.secondaryText,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _colors.muted,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          option(false, tr('Monthly')),
          option(true, tr('Semester, save {n}%', {'n': saving})),
        ],
      ),
    );
  }

  Widget _offerCard(StudentPlan plan, PlanOffer offer) {
    final isCurrent = offer.id == plan.offer.id;
    final isPopular = offer.id == 'plus';
    final price = _semester ? offer.semesterPrice : offer.monthPrice;
    final rupees = NumberFormat.decimalPattern('en');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPopular ? _colors.primary : _colors.border,
          width: isPopular ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  offer.name,
                  style: TextStyle(
                    color: _colors.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isCurrent)
                _badge(tr('Your plan'))
              else if (isPopular)
                _badge(tr('Popular')),
            ],
          ),
          const SizedBox(height: 4),
          if (price == 0)
            Text(tr('Free for every student'), style: _priceNote)
          else
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 7,
              children: [
                Text(
                  tr('Rs {n}', {'n': rupees.format(price)}),
                  style: TextStyle(
                    color: _colors.primary,
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _semester
                      ? tr('for 5 months, Rs {n} a month', {
                          'n': rupees.format((price / 5).round()),
                        })
                      : tr('for one month'),
                  style: _priceNote,
                ),
              ],
            ),
          const SizedBox(height: 12),
          for (final (text, included) in _features(offer))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    included
                        ? Icons.check_circle_rounded
                        : Icons.remove_circle_outline_rounded,
                    size: 17,
                    color: included ? _colors.success : _colors.hint,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      text,
                      style: TextStyle(
                        color: included ? _colors.text : _colors.secondaryText,
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (price > 0 && offer.rank >= plan.offer.rank) ...[
            const SizedBox(height: 6),
            if (!isCurrent && plan.offer.rank > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  tr(
                    'What is left of {old} is not lost. It becomes extra days on {plan}, at the same value.',
                    {'old': plan.offer.name, 'plan': offer.name},
                  ),
                  style: TextStyle(
                    color: _colors.secondaryText,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ),
            CustomButton(
              label: isCurrent
                  ? tr('Extend {plan}', {'plan': offer.name})
                  : tr('Choose {plan}', {'plan': offer.name}),
              height: 48,
              isOutlined: isCurrent || !isPopular,
              isLoading: _opening == offer.id,
              onPressed: _payments?.available == true && _opening == null
                  ? () => _buy(offer)
                  : null,
            ),
          ],
        ],
      ),
    );
  }

  List<(String, bool)> _features(PlanOffer offer) => [
    if (offer.rank == 0)
      (tr('Courses, timetable, planner, attendance and GPA'), true)
    else
      (tr('Everything in Free'), true),
    (tr('{n} AI Tutor questions a month', {'n': offer.limits['tutor']!}), true),
    (
      tr('{n} AI notes, summaries or quizzes a month', {
        'n': offer.limits['materials']!,
      }),
      true,
    ),
    (
      tr('{n} AI study plans a month', {'n': offer.limits['study_plans']!}),
      true,
    ),
    (
      tr('PDFs up to {pages} pages, quizzes up to {questions} questions', {
        'pages': offer.pdfPages,
        'questions': offer.quizQuestions,
      }),
      true,
    ),
    (tr('{size} for your files', {'size': _size(offer.storageBytes)}), true),
    (tr('Save notes and summaries as a PDF'), offer.savesPdf),
    (tr('Weekly AI progress report'), offer.limits['reports']! > 0),
  ];

  /// Units stay in English letters, as they do in the file list.
  static String _size(int bytes) {
    final megabytes = bytes / (1024 * 1024);
    if (megabytes >= 1024) {
      return '${(megabytes / 1024).toStringAsFixed(megabytes % 1024 == 0 ? 0 : 1)} GB';
    }
    final whole = bytes == 0 || megabytes >= 10;
    return '${megabytes.toStringAsFixed(whole ? 0 : 1)} MB';
  }

  Widget _badge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: _colors.tint,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _colors.tintBorder),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: _colors.primary,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _box(Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: _colors.tint,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _colors.tintBorder),
    ),
    child: child,
  );

  TextStyle get _priceNote =>
      TextStyle(color: _colors.secondaryText, fontSize: 13);
}
