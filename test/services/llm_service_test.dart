import 'package:daily_tracker_2/services/icon_service.dart';
import 'package:daily_tracker_2/services/llm_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('falls back when api key is unavailable', () async {
    final service = LlmService(
      endpoint: 'http://localhost/parse',
      iconService: IconService(),
    );

    final result = await service.parseTask(
      text: 'Worked on client bugfix for 2 hours',
      defaultDate: DateTime(2026, 5, 24),
    );

    expect(result.status, ParseStatus.missingApiKey);
    expect(result.task.title, contains('Worked on client bugfix'));
    expect(result.task.category, 'work');
    expect(result.task.durationMinutes, 120);
  });
}
