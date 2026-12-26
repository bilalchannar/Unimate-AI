import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'study_assistant_controller.dart';

class ChatMessage {
  const ChatMessage({
    required this.text,
    required this.fromStudent,
    required this.time,
  });
  final String text;
  final bool fromStudent;
  final DateTime time;

  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
    text: map['text'] as String,
    fromStudent: map['fromStudent'] as bool,
    time: DateTime.parse(map['time'] as String),
  );
  Map<String, dynamic> toMap() => {
    'text': text,
    'fromStudent': fromStudent,
    'time': time.toIso8601String(),
  };
}

/// The AI Tutor conversation. It outlives the chat screen and is kept on this
/// device, per student, until the student clears it or logs out.
class StudyChatController extends ChangeNotifier {
  StudyChatController({this._assistant});
  static final instance = StudyChatController();
  static const _limit = 100;

  StudyAssistantController? _assistant;
  String? _owner;
  List<ChatMessage> _messages = [];
  bool _sending = false;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isSending => _sending;

  static String _key(String owner) => 'chatHistory_$owner';

  Future<void> open(String owner) async {
    if (_owner == owner) return;
    _owner = owner;
    _messages = [];
    _sending = false;
    final prefs = await SharedPreferences.getInstance();
    if (_owner != owner) return;
    try {
      final saved = jsonDecode(prefs.getString(_key(owner)) ?? '[]') as List;
      _messages = [
        for (final item in saved)
          ChatMessage.fromMap(item as Map<String, dynamic>),
        ..._messages,
      ];
    } catch (_) {
      // An unreadable history must not block a new conversation.
    }
    notifyListeners();
  }

  /// Throws when the tutor cannot answer. The question stays in the chat.
  Future<void> send(String text, {required String language}) async {
    if (_sending) return;
    final owner = _owner;
    final history = [
      for (final message in _messages)
        {
          'role': message.fromStudent ? 'user' : 'assistant',
          'message': message.text,
        },
    ];
    _sending = true;
    try {
      await _add(
        ChatMessage(text: text, fromStudent: true, time: DateTime.now()),
      );
      if (_owner != owner) return;
      final answer = await (_assistant ??= StudyAssistantController()).ask(
        message: text,
        language: language,
        history: history,
      );
      if (_owner != owner) return;
      await _add(
        ChatMessage(text: answer, fromStudent: false, time: DateTime.now()),
      );
    } finally {
      if (_owner == owner) {
        _sending = false;
        notifyListeners();
      }
    }
  }

  Future<void> clear() async {
    _messages = [];
    notifyListeners();
    final owner = _owner;
    if (owner == null) return;
    await (await SharedPreferences.getInstance()).remove(_key(owner));
  }

  /// Removes the conversation of the student who is logging out.
  Future<void> forget(String owner) async {
    if (_owner == owner) {
      _owner = null;
      _messages = [];
      _sending = false;
    }
    await (await SharedPreferences.getInstance()).remove(_key(owner));
  }

  Future<void> _add(ChatMessage message) async {
    _messages = [..._messages, message];
    if (_messages.length > _limit) {
      _messages = _messages.sublist(_messages.length - _limit);
    }
    notifyListeners();
    final owner = _owner;
    if (owner == null) return;
    final data = jsonEncode([for (final item in _messages) item.toMap()]);
    final prefs = await SharedPreferences.getInstance();
    if (_owner == owner) await prefs.setString(_key(owner), data);
  }
}
