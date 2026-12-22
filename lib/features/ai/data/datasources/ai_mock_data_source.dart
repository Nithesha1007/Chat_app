import 'package:namma_chat/features/ai/domain/entities/ai_message_entity.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';

/// Phase 1 demo brain: simple rule-based / demo responses so the whole flow works.
/// Phase 4: write `AiGeminiDataSource` (Node.js backend -> Gemini API)
/// with this same interface and swap it in injection_container.dart.
abstract class AiDataSource {
  Future<AiMessageEntity> getReply(String prompt);
  Future<AiResult> run(AiRequest request);
}

class AiMockDataSource implements AiDataSource {
  @override
  Future<AiMessageEntity> getReply(String prompt) async {
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    return AiMessageEntity(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: _answer(prompt.toLowerCase()),
      time: DateTime.now(),
      isUser: false,
    );
  }

  @override
  Future<AiResult> run(AiRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final input = (request.text ?? '').trim();
    switch (request.tool) {
      case AiToolType.smartReply:
        return AiResult(items: _smartReplies(input));
      case AiToolType.grammar:
        return AiResult(text: _fixGrammar(input));
      case AiToolType.rewrite:
        return AiResult(text: _rewrite(input, request.tone ?? 'Friendly'));
      case AiToolType.translate:
        return AiResult(
            text: _translate(input, request.language ?? 'Tamil'));
      case AiToolType.explainSimply:
        return AiResult(
          text: input.isEmpty
              ? 'Nothing to explain yet.'
              : 'In simple words: "$input" means keeping everyone aligned and moving forward step by step.',
        );
      case AiToolType.summarizeChat:
        return AiResult(items: _summarizeChat(request.chatLines ?? const []));
      case AiToolType.extractTasks:
        return AiResult(tasks: _extractTasks(request.chatLines ?? const [], input));
      case AiToolType.describeImage:
        final img = request.fileName ?? 'image.jpg';
        return AiResult(
          text:
              'Demo description for "$img": A clear photo shared in the conversation showing the main subject in soft natural lighting.',
        );
      case AiToolType.summarizeDocument:
        final doc = request.fileName ?? 'document.pdf';
        return AiResult(
          text:
              'Demo summary for "$doc":\n• Outlines the key goals and timeline.\n• Lists action owners for the next milestone.\n• Notes open questions for review.',
        );
      case AiToolType.transcribeVoice:
        final audio = request.fileName ?? 'voice_note.m4a';
        return AiResult(
          text:
              'Hey! Just checking in about "$audio" — let me know when you are free to catch up today.',
        );
    }
  }

  List<String> _smartReplies(String incoming) {
    final lower = incoming.toLowerCase();
    if (lower.contains('?')) {
      return const [
        'Yes, sounds good!',
        'Let me check and get back to you.',
        'Sure, works for me 👍',
      ];
    }
    if (lower.contains('meet') || lower.contains('time') || lower.contains('tomorrow')) {
      return const [
        'I will be there!',
        'Can we do 10 mins later?',
        'Confirmed, see you then.',
      ];
    }
    return const [
      'Got it, thanks!',
      'Okay da, noted 👍',
      'Sounds great!',
    ];
  }

  String _fixGrammar(String text) {
    if (text.isEmpty) return '';
    var out = text
        .replaceAll(RegExp(r'\bteh\b', caseSensitive: false), 'the')
        .replaceAll(RegExp(r'\bdont\b', caseSensitive: false), "don't")
        .replaceAll(RegExp(r'\bim\b', caseSensitive: false), "I'm")
        .replaceAll(RegExp(r'\bu\b', caseSensitive: false), 'you')
        .replaceAll(RegExp(r'\bi\b'), 'I');
    out = out[0].toUpperCase() + out.substring(1);
    if (!RegExp(r'[.!?]$').hasMatch(out)) {
      out = '$out.';
    }
    return out;
  }

  String _rewrite(String text, String tone) {
    if (text.isEmpty) return '';
    final clean = _fixGrammar(text);
    return switch (tone) {
      'Formal' => 'Hello, I wanted to share the following: $clean Thank you.',
      'Friendly' => 'Hey! Just wanted to say — $clean 😊',
      'Short' => clean.split(RegExp(r'[.!?]')).first.trim(),
      'Polite' => 'Could you please note: $clean Much appreciated!',
      'Funny' => 'Plot twist: $clean 😄',
      _ => clean,
    };
  }

  String _translate(String text, String language) {
    if (text.isEmpty) return '';
    final lower = text.toLowerCase().trim();
    const dict = <String, Map<String, String>>{
      'Tamil': {
        'hello': 'Vanakkam',
        'hi': 'Vanakkam',
        'how are you?': 'Neenga eppadi irukeenga?',
        'thank you': 'Nandri',
        'good morning': 'Kaalai vanakkam',
      },
      'Hindi': {
        'hello': 'Namaste',
        'hi': 'Namaste',
        'how are you?': 'Aap kaise hain?',
        'thank you': 'Dhanyavaad',
        'good morning': 'Suprabhat',
      },
      'Telugu': {
        'hello': 'Namaskaram',
        'hi': 'Namaskaram',
        'how are you?': 'Meeru ela unnaru?',
        'thank you': 'Dhanyavaadalu',
      },
      'Malayalam': {
        'hello': 'Namaskaram',
        'hi': 'Namaskaram',
        'how are you?': 'Sukhamano?',
        'thank you': 'Nanni',
      },
    };
    final hit = dict[language]?[lower];
    if (hit != null) return hit;
    return '[$language demo] $text';
  }

  List<String> _summarizeChat(List<AiChatLine> lines) {
    if (lines.isEmpty) {
      return const [
        'No recent messages to summarize.',
        'Start chatting to generate a summary.',
        'Real Gemini summaries arrive in Phase 4.',
      ];
    }
    final senders = lines.map((e) => e.sender).toSet().join(', ');
    final first = lines.first.text;
    final last = lines.last.text;
    return [
      'Participants: $senders (${lines.length} messages).',
      'Started with: "${first.length > 60 ? '${first.substring(0, 60)}...' : first}".',
      'Latest update: "${last.length > 60 ? '${last.substring(0, 60)}...' : last}".',
    ];
  }

  List<AiTask> _extractTasks(List<AiChatLine> lines, String fallbackText) {
    const keywords = [
      'please',
      'send',
      'call',
      'check',
      'review',
      'submit',
      'meeting',
      'tomorrow',
    ];
    final found = <AiTask>[];
    for (final line in lines) {
      final lower = line.text.toLowerCase();
      if (keywords.any(lower.contains)) {
        found.add(AiTask(
          title: '${line.sender}: ${line.text}',
          due: lower.contains('tomorrow') ? 'Tomorrow' : null,
        ));
      }
    }
    if (found.isEmpty && fallbackText.isNotEmpty) {
      for (final sentence in fallbackText.split(RegExp(r'[.\n]+'))) {
        final s = sentence.trim();
        if (s.isEmpty) continue;
        if (keywords.any(s.toLowerCase().contains)) {
          found.add(AiTask(title: s));
        }
      }
    }
    if (found.isEmpty) {
      return const [
        AiTask(title: 'Review latest messages and follow up', due: 'Today'),
      ];
    }
    return found;
  }

  String _answer(String p) {
    if (p.contains('summar')) {
      return 'Summary (demo): Meeting tomorrow 10 AM, design files are ready, and the sprint review moved to Friday. Real chat summaries come once Gemini is connected in Phase 4.';
    }
    if (p.contains('reply')) {
      return 'Reply ideas (demo):\n1. Sure, I will check and tell you.\n2. Okay da, paakalam!\n3. Thanks, will update soon.';
    }
    if (p.contains('translate')) {
      return 'Translation (demo): "How are you?" -> "Neenga eppadi irukeenga?"';
    }
    if (p.contains('explain')) {
      return 'Simple explanation (demo): BLoC means the UI only sends events, and a separate class decides the new state. So the screen stays clean.';
    }
    if (p.contains('hi') || p.contains('hello') || p.contains('vanakkam')) {
      return 'Vanakkam! Naan Namma AI. Summaries, replies, translation - ethu venum?';
    }
    return 'Nalla question! This is a demo answer. In Phase 4 I will be connected to Gemini and give you a real response.';
  }
}
