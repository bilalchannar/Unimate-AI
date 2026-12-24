import '../l10n/tr.dart';
import '../widgets/semester_label.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../controllers/study_chat_controller.dart';
import '../routes/app_routes.dart';
import '../services/app_preferences.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/rich_content.dart';

class AiTutorScreen extends StatefulWidget {
  const AiTutorScreen({super.key});
  @override
  State<AiTutorScreen> createState() => _AiTutorScreenState();
}

class _AiTutorScreenState extends State<AiTutorScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _chat = StudyChatController.instance;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  String _language = AppPreferences.instance.language;
  List<ChatMessage> get _messages => _chat.messages;
  bool get _sending => _chat.isSending;

  @override
  void initState() {
    super.initState();
    _chat.addListener(_onChat);
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) _chat.open(user.id);
    if (_messages.isNotEmpty) _scrollToEnd();
  }

  void _onChat() {
    if (!mounted) return;
    setState(() {});
    _scrollToEnd();
  }

  Future<void> _clearChat() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('Clear chat?')),
        content: Text(tr('Remove all messages from this conversation?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(tr('Clear')),
          ),
        ],
      ),
    );
    if (yes == true) await _chat.clear();
  }

  @override
  void dispose() {
    _chat.removeListener(_onChat);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _colors.background,
    resizeToAvoidBottomInset: true,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          _brandHeader(),
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 13, 20, 12),
              children: [
                Text(tr('STUDY ASSISTANT'), style: _eyebrow),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(child: Text(tr('AI Tutor Chat'), style: _title)),
                    IconButton(
                      tooltip: tr('Saved notes and summaries'),
                      onPressed: () => context.push(AppRoutes.savedMaterials),
                      icon: const Icon(Icons.bookmarks_outlined),
                    ),
                    if (_messages.isNotEmpty)
                      IconButton(
                        tooltip: tr('Clear chat'),
                        onPressed: _sending ? null : _clearChat,
                        icon: const Icon(Icons.delete_outline),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  tr('Get unstuck, one question at a time.'),
                  style: _subtitle,
                ),
                const SizedBox(height: 12),
                _languageSelector(),
                const SizedBox(height: 12),
                _banner(),
                const SizedBox(height: 12),
                if (_messages.isEmpty) ...[
                  Text(
                    tr('Suggested prompts'),
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 7,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _sending
                            ? null
                            : () => _send(
                                tr('Quiz me on a topic I have studied.'),
                              ),
                        icon: const Icon(Icons.help_outline, size: 14),
                        label: Text(
                          tr('Quiz me'),
                          style: TextStyle(fontSize: 11),
                        ),
                        style: _promptStyle(),
                      ),
                      OutlinedButton.icon(
                        onPressed: _sending
                            ? null
                            : () => _send(tr('Explain a topic I am studying.')),
                        icon: const Icon(Icons.menu_book_outlined, size: 14),
                        label: Text(
                          tr('Explain a topic'),
                          style: TextStyle(fontSize: 11),
                        ),
                        style: _promptStyle(),
                      ),
                      OutlinedButton.icon(
                        onPressed: _sending
                            ? null
                            : () => context.push(AppRoutes.aiMaterialGenerator),
                        icon: const Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 14,
                        ),
                        label: Text(
                          tr('Study a PDF'),
                          style: TextStyle(fontSize: 11),
                        ),
                        style: _promptStyle(),
                      ),
                    ],
                  ),
                ] else ...[
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Text(
                        _timeLabel(_messages.first.time),
                        style: TextStyle(
                          color: _colors.secondaryText,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                  ..._messages.map(_messageBubble),
                  if (_sending)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        children: [
                          SizedBox(width: 30),
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _colors.primary,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            tr('UniMate AI is thinking…'),
                            style: TextStyle(
                              color: _colors.secondaryText,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          _inputBar(),
          const MainBottomNavigation(selectedIndex: 3),
        ],
      ),
    ),
  );

  Widget _brandHeader() => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    decoration: BoxDecoration(
      color: _colors.surface,
      border: Border(bottom: BorderSide(color: _colors.divider)),
    ),
    child: Row(
      children: [
        const UniMateLogo(),
        const SizedBox(width: 9),
        const UniMateWordmark(),
        const Spacer(),
        _semesterChip(),
      ],
    ),
  );
  Widget _semesterChip() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: _colors.tint,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        Icon(Icons.calendar_month_outlined, color: _colors.primary, size: 13),
        SizedBox(width: 5),
        SemesterLabel(),
      ],
    ),
  );

  Widget _languageSelector() => Row(
    children: [
      Icon(Icons.language, color: _colors.secondaryText, size: 15),
      const SizedBox(width: 6),
      ...['English', 'Urdu', 'Roman Urdu'].map(
        (language) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 5),
          child: ChoiceChip(
            label: Text(
              language == 'Urdu' ? 'اردو' : language,
              style: TextStyle(
                fontSize: 10,
                color: _language == language
                    ? _colors.primary
                    : _colors.secondaryText,
              ),
            ),
            selected: _language == language,
            showCheckmark: false,
            onSelected: (_) => setState(() => _language = language),
            backgroundColor: _colors.surface,
            selectedColor: _colors.tint,
            side: BorderSide(
              color: _language == language
                  ? _colors.tintBorder
                  : _colors.border,
            ),
            visualDensity: VisualDensity.standard,
          ),
        ),
      ),
    ],
  );

  Widget _banner() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: AppColors.signatureGradient,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: .12),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'UNIMATE AI',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: trSpacing(.8),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tr('Your personal study tutor'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                tr('Get explanations, examples, and practice.'),
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white54),
          ),
          child: const Icon(Icons.auto_awesome, color: Colors.white, size: 28),
        ),
      ],
    ),
  );

  Widget _messageBubble(ChatMessage message) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      mainAxisAlignment: message.fromStudent
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!message.fromStudent)
          Container(
            width: 29,
            height: 29,
            decoration: BoxDecoration(
              color: _colors.tint,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(Icons.auto_awesome, color: _colors.primary, size: 15),
          ),
        if (!message.fromStudent) const SizedBox(width: 7),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: message.fromStudent ? AppColors.primary : _colors.surface,
              borderRadius: BorderRadius.circular(14),
              border: message.fromStudent
                  ? null
                  : Border.all(color: _colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!message.fromStudent)
                  Text(
                    'UniMate AI',
                    style: TextStyle(
                      color: _colors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (!message.fromStudent) const SizedBox(height: 3),
                if (message.fromStudent)
                  Text(
                    message.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  )
                else
                  RichContent(
                    message.text,
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _inputBar() => Container(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
    decoration: BoxDecoration(color: _colors.background),
    child: Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 6, 5),
      decoration: BoxDecoration(
        color: _colors.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _colors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: tr('Attach a PDF for study'),
            onPressed: () =>
                context.push('${AppRoutes.aiMaterialGenerator}?mode=attach'),
            icon: Icon(
              Icons.attach_file,
              color: _colors.secondaryText,
              size: 18,
            ),
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: tr('Ask a study question...'),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 9),
                hintStyle: TextStyle(
                  color: _colors.secondaryText,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          IconButton.filled(
            tooltip: tr('Send question'),
            onPressed: _sending ? null : () => _send(),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
            icon: const Icon(Icons.send_outlined, size: 18),
          ),
        ],
      ),
    ),
  );

  Future<void> _send([String? suggested]) async {
    final text = (suggested ?? _input.text).trim();
    if (text.isEmpty || _sending) return;
    _input.clear();
    try {
      await _chat.send(text, language: _language);
    } catch (error) {
      if (mounted) {
        final message = error is StateError
            ? error.message
            : error.toString().contains('401') ||
                  error.toString().contains('403')
            ? tr('Please sign in again to use the study tutor.')
            : tr(
                'The study tutor is unavailable. Check your connection and try again.',
              );
        _notice(message);
      }
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _notice(String text, {bool success = false}) =>
      showNotice(context, text, success: success);
  String _timeLabel(DateTime date) {
    final day = DateUtils.isSameDay(date, DateTime.now())
        ? tr('Today')
        : trDate('MMM d', date);
    return tr('{day}, {time}', {'day': day, 'time': trTime(date)});
  }

  ButtonStyle _promptStyle() => OutlinedButton.styleFrom(
    foregroundColor: _colors.primary,
    backgroundColor: _colors.surface,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    minimumSize: Size.zero,
    side: BorderSide(color: _colors.border),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
  );

  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: trSpacing(.8),
  );
  TextStyle get _title =>
      TextStyle(color: _colors.text, fontSize: 27, fontWeight: FontWeight.w700);
  TextStyle get _subtitle =>
      TextStyle(color: _colors.secondaryText, fontSize: 13);
}
