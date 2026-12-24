import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unimate_ai/controllers/study_assistant_controller.dart';
import 'package:unimate_ai/controllers/study_chat_controller.dart';

class _Assistant implements StudyAssistantController {
  Completer<String> answer = Completer();
  List<Map<String, String>> history = [];

  @override
  Future<String> ask({
    required String message,
    required String language,
    required List<Map<String, String>> history,
  }) {
    this.history = history;
    return answer.future;
  }
}

void main() {
  late _Assistant assistant;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    assistant = _Assistant();
  });

  List<String> texts(StudyChatController chat) => [
    for (final message in chat.messages) message.text,
  ];

  test('the conversation is kept and reopened for the same student', () async {
    final chat = StudyChatController(assistant: assistant);
    await chat.open('student-1');
    final sending = chat.send('What is ATP?', language: 'English');
    expect(chat.isSending, true);
    assistant.answer.complete('Energy carrier');
    await sending;
    expect(chat.isSending, false);

    final reopened = StudyChatController(assistant: assistant);
    await reopened.open('student-1');
    expect(texts(reopened), ['What is ATP?', 'Energy carrier']);
    expect(reopened.messages.last.fromStudent, false);

    assistant.answer = Completer()..complete('Glucose');
    await reopened.send('And sugar?', language: 'English');
    expect(assistant.history, [
      {'role': 'user', 'message': 'What is ATP?'},
      {'role': 'assistant', 'message': 'Energy carrier'},
    ]);
  });

  test('another student never sees it, and logging out removes it', () async {
    final chat = StudyChatController(assistant: assistant);
    await chat.open('student-1');
    assistant.answer.complete('Reply');
    await chat.send('Private question', language: 'English');

    await chat.open('student-2');
    expect(chat.messages, isEmpty);
    await chat.open('student-1');
    expect(texts(chat), ['Private question', 'Reply']);

    await chat.forget('student-1');
    await chat.open('student-1');
    expect(chat.messages, isEmpty);
  });

  test('a late answer is dropped after logging out', () async {
    final chat = StudyChatController(assistant: assistant);
    await chat.open('student-1');
    final sending = chat.send('Question', language: 'English');
    await chat.forget('student-1');
    await chat.open('student-2');
    assistant.answer.complete('Late reply');
    await sending;
    expect(chat.messages, isEmpty);
    expect(chat.isSending, false);
  });

  test('a failed request keeps the question and allows another', () async {
    final chat = StudyChatController(assistant: assistant);
    await chat.open('student-1');
    final failure = expectLater(
      chat.send('Question', language: 'English'),
      throwsStateError,
    );
    await pumpEventQueue();
    assistant.answer.completeError(StateError('offline'));
    await failure;
    expect(texts(chat), ['Question']);
    expect(chat.isSending, false);
    await chat.clear();
    expect(chat.messages, isEmpty);
  });
}
