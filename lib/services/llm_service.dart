import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import '../models/task.dart';
import 'icon_service.dart';

enum ParseStatus { success, geminiUnreachable, missingApiKey }

class ParseResult {
  const ParseResult({
    required this.task,
    required this.status,
    this.httpStatus,
    this.errorDetail,
  });

  final TrackerTask task;
  final ParseStatus status;
  final int? httpStatus;
  final String? errorDetail;
}

class LlmService {
  LlmService({
    required this.endpoint,
    required this.iconService,
    FlutterSecureStorage? secureStorage,
    http.Client? client,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _client = client ?? http.Client();

  final String endpoint;
  final IconService iconService;
  final FlutterSecureStorage _secureStorage;
  final http.Client _client;
  final Uuid _uuid = const Uuid();

  Future<void> saveApiKey(String value) async {
    await _secureStorage.write(key: 'llm_api_key', value: value);
  }

  Future<String?> readApiKey() => _secureStorage.read(key: 'llm_api_key');

  Future<ParseResult> parseTask({
    required String text,
    required DateTime defaultDate,
    String source = 'text',
  }) async {
    String? apiKey;
    try {
      apiKey = await readApiKey();
    } catch (_) {
      apiKey = null;
    }
    if (apiKey == null || apiKey.isEmpty) {
      try {
        apiKey = dotenv.maybeGet('GEMINI_API_KEY');
      } catch (_) {
        apiKey = null;
      }
    }
    if (apiKey == null || apiKey.isEmpty) {
      return ParseResult(
        task: _fallbackParse(
          text: text,
          defaultDate: defaultDate,
          source: source,
        ),
        status: ParseStatus.missingApiKey,
        errorDetail: 'GEMINI_API_KEY is empty or missing',
      );
    }

    final iconKeys = iconService.availableKeys.join(', ');
    final categories = kTaskCategories.join(', ');
    final prompt =
        '''
You are a task extraction service.
Return ONLY valid JSON with keys:
- title (string)
- category (string): Extract the specific category/project mentioned in the text if any. If none is mentioned, use the most appropriate one from this list: [$categories].
- date (YYYY-MM-DD)
- start_time (HH:MM or null)
- duration_minutes (integer)
- summary (string)
- icon_key (one of: $iconKeys)

Input text: "$text"
Default date: ${_dateString(defaultDate)}
''';

    final payload = {
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'temperature': 0.2,
      },
    };

    try {
      final response = await _client.post(
        Uri.parse(endpoint),
        headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
        body: jsonEncode(payload),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final llmJson = _extractGeminiJson(decoded);
        if (llmJson != null) {
          return ParseResult(
            task: _fromLlmJson(
              llmJson,
              text: text,
              source: source,
              defaultDate: defaultDate,
            ),
            status: ParseStatus.success,
          );
        }
        return ParseResult(
          task: _fallbackParse(
            text: text,
            defaultDate: defaultDate,
            source: source,
          ),
          status: ParseStatus.geminiUnreachable,
          httpStatus: response.statusCode,
          errorDetail:
              'Gemini returned success status but no valid JSON payload',
        );
      }
      return ParseResult(
        task: _fallbackParse(
          text: text,
          defaultDate: defaultDate,
          source: source,
        ),
        status: ParseStatus.geminiUnreachable,
        httpStatus: response.statusCode,
        errorDetail: _extractGeminiError(response.body),
      );
    } catch (_) {
      // Fallback below.
    }

    return ParseResult(
      task: _fallbackParse(
        text: text,
        defaultDate: defaultDate,
        source: source,
      ),
      status: ParseStatus.geminiUnreachable,
      errorDetail: 'Network/transport error while calling Gemini',
    );
  }

  String _extractGeminiError(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic>) {
          final message = error['message'] as String?;
          final status = error['status'] as String?;
          if (message != null && status != null) {
            return '$status: $message';
          }
          if (message != null) return message;
        }
      }
    } catch (_) {
      // Use raw body fallback.
    }
    final compact = body.replaceAll('\n', ' ').trim();
    if (compact.isEmpty) return 'Empty error response';
    return compact.length > 220 ? '${compact.substring(0, 220)}...' : compact;
  }

  Map<String, dynamic>? _extractGeminiJson(Map<String, dynamic> response) {
    final candidates = response['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      return null;
    }
    final first = candidates.first;
    if (first is! Map<String, dynamic>) {
      return null;
    }
    final content = first['content'];
    if (content is! Map<String, dynamic>) {
      return null;
    }
    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) {
      return null;
    }
    final firstPart = parts.first;
    if (firstPart is! Map<String, dynamic>) {
      return null;
    }
    final text = firstPart['text'];
    if (text is! String || text.trim().isEmpty) {
      return null;
    }

    final cleaned = _stripCodeFences(text.trim());
    try {
      final direct = jsonDecode(cleaned);
      if (direct is Map<String, dynamic>) {
        return direct;
      }
    } catch (_) {
      final extracted = _extractFirstJsonObject(cleaned);
      if (extracted != null) {
        try {
          final parsed = jsonDecode(extracted);
          if (parsed is Map<String, dynamic>) {
            return parsed;
          }
        } catch (_) {
          return null;
        }
      }
    }
    return null;
  }

  String _stripCodeFences(String input) {
    final trimmed = input.trim();
    if (trimmed.startsWith('```')) {
      final lines = trimmed.split('\n').toList();
      if (lines.isNotEmpty && lines.first.startsWith('```')) {
        lines.removeAt(0);
      }
      if (lines.isNotEmpty && lines.last.trim() == '```') {
        lines.removeLast();
      }
      return lines.join('\n').trim();
    }
    return trimmed;
  }

  String? _extractFirstJsonObject(String input) {
    final start = input.indexOf('{');
    if (start == -1) return null;
    var depth = 0;
    for (var i = start; i < input.length; i++) {
      final char = input[i];
      if (char == '{') depth++;
      if (char == '}') depth--;
      if (depth == 0) {
        return input.substring(start, i + 1);
      }
    }
    return null;
  }

  TrackerTask _fromLlmJson(
    Map<String, dynamic> map, {
    required String text,
    required String source,
    required DateTime defaultDate,
  }) {
    final now = DateTime.now();
    final category = (map['category'] as String?) ?? 'personal';
    final iconKey =
        (map['icon_key'] as String?) ??
        iconService.defaultIconForCategory(category);
    final duration = _parseDuration(map['duration_minutes']);
    final task = TrackerTask(
      id: _uuid.v4(),
      title: (map['title'] as String?)?.trim().isNotEmpty == true
          ? (map['title'] as String).trim()
          : 'Untitled task',
      category: kTaskCategories.contains(category) ? category : 'personal',
      date:
          DateTime.tryParse((map['date'] as String?) ?? '') ??
          DateTime(defaultDate.year, defaultDate.month, defaultDate.day),
      startTime: _parseTime(map['start_time'] as String?),
      durationMinutes: duration ?? 30,
      summary: (map['summary'] as String?) ?? text,
      iconKey: iconKey,
      source: source,
      rawText: text,
      createdAt: now,
      updatedAt: now,
      syncStatus: 'synced',
    );

    final validationError = task.validate();
    if (validationError != null) {
      return _fallbackParse(
        text: text,
        defaultDate: defaultDate,
        source: source,
      );
    }
    return task;
  }

  int? _parseDuration(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }

  TrackerTask _fallbackParse({
    required String text,
    required DateTime defaultDate,
    required String source,
  }) {
    final now = DateTime.now();
    final lower = text.toLowerCase();
    final category = _inferCategory(lower);
    final duration = _inferDuration(lower) ?? 30;
    final inferredDate = lower.contains('yesterday')
        ? DateTime(defaultDate.year, defaultDate.month, defaultDate.day - 1)
        : DateTime(defaultDate.year, defaultDate.month, defaultDate.day);

    return TrackerTask(
      id: _uuid.v4(),
      title: text.split('.').first.trim().isEmpty
          ? 'Untitled task'
          : text.split('.').first.trim(),
      category: category,
      date: inferredDate,
      startTime: _inferStartTime(lower),
      durationMinutes: duration.clamp(5, 1440),
      summary: text,
      iconKey: iconService.defaultIconForCategory(category),
      source: source,
      rawText: text,
      createdAt: now,
      updatedAt: now,
      syncStatus: 'pending_parse',
    );
  }

  String _inferCategory(String lower) {
    if (lower.contains('work') ||
        lower.contains('meeting') ||
        lower.contains('client')) {
      return 'work';
    }
    if (lower.contains('run') ||
        lower.contains('gym') ||
        lower.contains('walk')) {
      return 'health';
    }
    if (lower.contains('study') ||
        lower.contains('read') ||
        lower.contains('course')) {
      return 'study';
    }
    if (lower.contains('buy') ||
        lower.contains('shop') ||
        lower.contains('grocery')) {
      return 'errands';
    }
    if (lower.contains('focus') || lower.contains('deep work')) {
      return 'focus';
    }
    return 'personal';
  }

  int? _inferDuration(String lower) {
    final regex = RegExp(r'(\d+)\s*(min|mins|minutes|hour|hours|hr|hrs)');
    final match = regex.firstMatch(lower);
    if (match == null) return null;
    final value = int.tryParse(match.group(1) ?? '');
    final unit = match.group(2) ?? '';
    if (value == null) return null;
    if (unit.startsWith('h')) return value * 60;
    return value;
  }

  TimeOfDay? _inferStartTime(String lower) {
    final regex = RegExp(r'(\d{1,2}):(\d{2})');
    final match = regex.firstMatch(lower);
    if (match == null) return null;
    final hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  TimeOfDay? _parseTime(String? value) {
    if (value == null || value.isEmpty) return null;
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _dateString(DateTime date) {
    return DateTime(
      date.year,
      date.month,
      date.day,
    ).toIso8601String().split('T').first;
  }
}
