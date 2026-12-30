import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import 'agent_prompts.dart';

class AiUnavailableError implements Exception {
  const AiUnavailableError([this.message = AppConfig.aiUnavailableMessage]);

  final String message;

  @override
  String toString() => message;
}

class GeminiFunctionCall {
  const GeminiFunctionCall({required this.name, required this.args, this.id});

  final String? id;
  final String name;
  final Map<String, dynamic> args;
}

class LlmTurnResult {
  const LlmTurnResult({
    required this.text,
    required this.functionCalls,
    required this.rawModelContent,
  });

  final String text;
  final List<GeminiFunctionCall> functionCalls;
  final Map<String, dynamic> rawModelContent;
}

abstract class LlmProvider {
  Future<LlmTurnResult> generateTurn({
    required String systemInstruction,
    required List<Map<String, dynamic>> contents,
  });
}

/// Calls Gemini REST API (`generateContent`) using header authentication
/// and automatic 404 model fallback to `gemini-3.5-flash-lite`.
class GeminiHttpLlmProvider implements LlmProvider {
  GeminiHttpLlmProvider({
    required this._apiKey,
    String model = AppConfig.geminiModel,
    http.Client? client,
  }) : _model = model.trim().isEmpty
           ? AppConfig.defaultGeminiModel
           : model.trim(),
       _client = client ?? http.Client();

  final String _apiKey;
  final String _model;
  final http.Client _client;

  Future<http.Response> _call({
    required String model,
    required String systemInstruction,
    required List<Map<String, dynamic>> contents,
  }) {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/'
      '${Uri.encodeComponent(model)}:generateContent',
    );
    return _client
        .post(
          uri,
          headers: <String, String>{
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          body: jsonEncode(<String, dynamic>{
            'systemInstruction': <String, dynamic>{
              'parts': <Map<String, dynamic>>[
                <String, dynamic>{'text': systemInstruction},
              ],
            },
            'contents': contents,
            'tools': <Map<String, dynamic>>[
              <String, dynamic>{
                'functionDeclarations': geminiFunctionDeclarations,
              },
            ],
            'generationConfig': <String, dynamic>{'temperature': 0.2},
          }),
        )
        .timeout(const Duration(seconds: 25));
  }

  @override
  Future<LlmTurnResult> generateTurn({
    required String systemInstruction,
    required List<Map<String, dynamic>> contents,
  }) async {
    if (_apiKey.trim().isEmpty) {
      throw const AiUnavailableError('GEMINI_API_KEY belum dikonfigurasi.');
    }

    http.Response response;
    try {
      response = await _call(
        model: _model,
        systemInstruction: systemInstruction,
        contents: contents,
      );
      if (response.statusCode == 404 &&
          _model != AppConfig.defaultGeminiModel) {
        response = await _call(
          model: AppConfig.defaultGeminiModel,
          systemInstruction: systemInstruction,
          contents: contents,
        );
      }
    } on TimeoutException {
      throw const AiUnavailableError(
        'Gagal menghubungi penyedia AI (timeout).',
      );
    } catch (_) {
      throw const AiUnavailableError(
        'Gagal menghubungi penyedia AI (jaringan).',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiUnavailableError(
        'Penyedia AI mengembalikan status ${response.statusCode}.',
      );
    }

    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw const AiUnavailableError('Respons penyedia AI tidak dapat dibaca.');
    }

    final candidates = data['candidates'];
    if (candidates is! List<dynamic> || candidates.isEmpty) {
      throw const AiUnavailableError('Penyedia AI tidak mengembalikan konten.');
    }
    final first = candidates.first as Map<String, dynamic>?;
    final content = first?['content'] as Map<String, dynamic>?;
    final rawParts = content?['parts'];
    if (rawParts is! List<dynamic> || rawParts.isEmpty) {
      throw const AiUnavailableError('Penyedia AI tidak mengembalikan konten.');
    }

    final textParts = <String>[];
    final functionCalls = <GeminiFunctionCall>[];

    for (final part in rawParts) {
      if (part is! Map<String, dynamic>) continue;
      if (part.containsKey('functionCall') &&
          part['functionCall'] is Map<String, dynamic>) {
        final fc = part['functionCall'] as Map<String, dynamic>;
        final name = fc['name'];
        if (name is String && name.isNotEmpty) {
          final rawArgs = fc['args'];
          functionCalls.add(
            GeminiFunctionCall(
              id: fc['id'] is String ? fc['id'] as String : null,
              name: name,
              args: rawArgs is Map<String, dynamic>
                  ? rawArgs
                  : const <String, dynamic>{},
            ),
          );
        }
      } else if (part['text'] is String) {
        textParts.add(part['text'] as String);
      }
    }

    return LlmTurnResult(
      text: textParts.join('\n').trim(),
      functionCalls: functionCalls,
      rawModelContent: <String, dynamic>{'role': 'model', 'parts': rawParts},
    );
  }
}
