import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/study_assistant_controller.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class _ChatMessage {
  const _ChatMessage({
    required this.text,
    required this.fromStudent,
    required this.time,
  });
  final String text;
  final bool fromStudent;
  final DateTime time;
}

class AiTutorScreen extends StatefulWidget {
  const AiTutorScreen({super.key});
  @override
  State<AiTutorScreen> createState() => _AiTutorScreenState();
}

class _AiTutorScreenState extends State<AiTutorScreen> {
  final _controller = StudyAssistantController();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_ChatMessage> _messages = [];
  String _language = 'English';
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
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
                const Text('STUDY ASSISTANT', style: _eyebrow),
                const SizedBox(height: 4),
                const Text('AI Tutor Chat', style: _title),
                const SizedBox(height: 2),
                const Text(
                  'Get unstuck, one question at a time.',
                  style: _subtitle,
                ),
                const SizedBox(height: 12),
                _languageSelector(),
                const SizedBox(height: 12),
                _banner(),
                const SizedBox(height: 12),
                if (_messages.isEmpty) ...[
                  const Text(
                    'Suggested prompts',
                    style: TextStyle(
                      color: AppColors.primaryText,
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
                            : () => _send('Quiz me on a topic I have studied.'),
                        icon: const Icon(Icons.help_outline, size: 14),
                        label: const Text(
                          'Quiz me',
                          style: TextStyle(fontSize: 11),
                        ),
                        style: _promptStyle(),
                      ),
                      OutlinedButton.icon(
                        onPressed: _sending
                            ? null
                            : () => _send('Explain a topic I am studying.'),
                        icon: const Icon(Icons.menu_book_outlined, size: 14),
                        label: const Text(
                          'Explain a topic',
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
                        label: const Text(
                          'Study a PDF',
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
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                  ..._messages.map(_messageBubble),
                  if (_sending)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 9),
                      child: Row(
                        children: [
                          SizedBox(width: 30),
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'UniMate AI is thinking…',
                            style: TextStyle(
                              color: AppColors.secondaryText,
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
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
    ),
    child: Row(
      children: [
        Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.school_outlined,
            color: Colors.white,
            size: 21,
          ),
        ),
        const SizedBox(width: 9),
        const Text(
          'UniMate',
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Text(
          ' AI',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        _semesterChip(),
      ],
    ),
  );
  Widget _semesterChip() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFFEEF2FF),
      borderRadius: BorderRadius.circular(18),
    ),
    child: const Row(
      children: [
        Icon(Icons.calendar_month_outlined, color: AppColors.primary, size: 13),
        SizedBox(width: 5),
        Text(
          'Semester 04',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _languageSelector() => Row(
    children: [
      const Icon(Icons.language, color: AppColors.secondaryText, size: 15),
      const SizedBox(width: 6),
      ...['English', 'Urdu', 'Roman Urdu'].map(
        (language) => Padding(
          padding: const EdgeInsets.only(right: 5),
          child: ChoiceChip(
            label: Text(
              language,
              style: TextStyle(
                fontSize: 10,
                color: _language == language
                    ? AppColors.primary
                    : AppColors.secondaryText,
              ),
            ),
            selected: _language == language,
            showCheckmark: false,
            onSelected: (_) => setState(() => _language = language),
            backgroundColor: Colors.white,
            selectedColor: const Color(0xFFEEF2FF),
            side: BorderSide(
              color: _language == language
                  ? const Color(0xFFDDE3FF)
                  : const Color(0xFFDCE4F0),
            ),
            visualDensity: VisualDensity.compact,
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
              const Text(
                'UNIMATE AI',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .8,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Your personal study tutor',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Get explanations, examples, and practice.',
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

  Widget _messageBubble(_ChatMessage message) => Padding(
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
              color: const Color(0xFFEEF2FF),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.auto_awesome,
              color: AppColors.primary,
              size: 15,
            ),
          ),
        if (!message.fromStudent) const SizedBox(width: 7),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: message.fromStudent ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: message.fromStudent
                  ? null
                  : Border.all(color: const Color(0xFFDCE4F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!message.fromStudent)
                  const Text(
                    'UniMate AI',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                if (!message.fromStudent) const SizedBox(height: 3),
                Text(
                  message.text,
                  style: TextStyle(
                    color: message.fromStudent
                        ? Colors.white
                        : AppColors.primaryText,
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
    decoration: const BoxDecoration(color: AppColors.background),
    child: Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 6, 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFDCE4F0)),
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
            onPressed: () => context.push(AppRoutes.aiMaterialGenerator),
            icon: const Icon(
              Icons.attach_file,
              color: AppColors.secondaryText,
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
              decoration: const InputDecoration(
                hintText: 'Ask a study question...',
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 9),
                hintStyle: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 5),
          IconButton.filled(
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
    setState(() {
      _sending = true;
      _messages.add(
        _ChatMessage(text: text, fromStudent: true, time: DateTime.now()),
      );
    });
    _scrollToEnd();
    try {
      final history = _messages
          .take(_messages.length - 1)
          .map(
            (message) => {
              'role': message.fromStudent ? 'user' : 'assistant',
              'message': message.text,
            },
          )
          .toList();
      final answer = await _controller.ask(
        message: text,
        language: _language,
        history: history,
      );
      if (mounted) {
        setState(
          () => _messages.add(
            _ChatMessage(
              text: answer,
              fromStudent: false,
              time: DateTime.now(),
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        final message =
            error.toString().contains('401') || error.toString().contains('403')
            ? 'Please sign in again to use the study tutor.'
            : 'The secure AI service is unavailable. Configure the authenticated /ai/chat backend to send questions.';
        _notice(message);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToEnd();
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

  void _notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  String _timeLabel(DateTime date) {
    final hour = date.hour > 12 ? date.hour - 12 : date.hour;
    final minute = date.minute.toString().padLeft(2, '0');
    return 'Today, $hour:$minute ${date.hour >= 12 ? 'PM' : 'AM'}';
  }

  ButtonStyle _promptStyle() => OutlinedButton.styleFrom(
    foregroundColor: AppColors.primary,
    backgroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    minimumSize: Size.zero,
    side: const BorderSide(color: Color(0xFFDCE4F0)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
  );
}

const _eyebrow = TextStyle(
  color: AppColors.primary,
  fontSize: 10,
  fontWeight: FontWeight.w800,
  letterSpacing: .8,
);
const _title = TextStyle(
  color: AppColors.primaryText,
  fontSize: 27,
  fontWeight: FontWeight.w700,
);
const _subtitle = TextStyle(color: AppColors.secondaryText, fontSize: 13);
