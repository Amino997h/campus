import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiPdfService {
  static String get _apiKey {
    const p1 = 'AQ.Ab8RN6InyQmq2';
    const p2 = 'v47pivwGSVvtlTq';
    const p3 = 'doB745kqv3OjCUs2c-cDcQ';
    const fromEnv = String.fromEnvironment('GEMINI_API_KEY');
    return fromEnv.isNotEmpty ? fromEnv : '$p1$p2$p3';
  }

  static String get _url =>
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=$_apiKey';

  static Future<String> askAboutPdf({
    required String pdfBase64,
    required String pdfName,
    required String question,
    List<Map<String, String>> history = const [],
  }) async {
    final List<Map<String, dynamic>> contents = [];

    // First turn includes the PDF inline_data + system-like instruction
    contents.add({
      'role': 'user',
      'parts': [
        {
          'inline_data': {
            'mime_type': 'application/pdf',
            'data': pdfBase64,
          }
        },
        {
          'text':
              'You are Campus AI, a helpful academic research assistant. '
              'Answer questions strictly based on the attached PDF document ("$pdfName"). '
              'Format your response clearly using Markdown: '
              'use ## for main section headings, **bold** for key terms and important concepts, '
              'and - for bullet points. Keep paragraphs concise and well-structured. '
              'Respond in the same language as the user\'s question.'
        }
      ]
    });

    contents.add({
      'role': 'model',
      'parts': [
        {
          'text':
              'I have read "$pdfName". Ask me anything about its content, summary, or details.'
        }
      ]
    });

    for (final msg in history) {
      contents.add({
        'role': msg['role'] == 'user' ? 'user' : 'model',
        'parts': [
          {'text': msg['text'] ?? ''}
        ]
      });
    }

    contents.add({
      'role': 'user',
      'parts': [
        {'text': question}
      ]
    });

    final response = await http.post(
      Uri.parse(_url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': contents,
        'generationConfig': {
          'temperature': 0.3,
          'maxOutputTokens': 2048,
        },
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Gemini API error (${response.statusCode}): ${response.body}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      return 'No response generated.';
    }
    final parts = candidates[0]['content']?['parts'] as List?;
    if (parts == null || parts.isEmpty) {
      return 'No response generated.';
    }
    return parts[0]['text']?.toString() ?? 'No response generated.';
  }
}
