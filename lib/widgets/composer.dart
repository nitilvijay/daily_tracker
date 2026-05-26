import 'package:flutter/material.dart';

class Composer extends StatelessWidget {
  const Composer({
    super.key,
    required this.controller,
    required this.transcript,
    required this.isListening,
    required this.onSubmit,
    required this.onMicHoldStart,
    required this.onMicHoldEnd,
  });

  final TextEditingController controller;
  final String transcript;
  final bool isListening;
  final VoidCallback onSubmit;
  final VoidCallback onMicHoldStart;
  final VoidCallback onMicHoldEnd;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              controller: controller,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Log your work quickly...',
                border: OutlineInputBorder(),
              ),
            ),
            if (transcript.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Transcript: $transcript'),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                GestureDetector(
                  onLongPressStart: (_) => onMicHoldStart(),
                  onLongPressEnd: (_) => onMicHoldEnd(),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: isListening
                        ? Colors.red.shade100
                        : Colors.blue.shade100,
                    child: Icon(isListening ? Icons.mic : Icons.mic_none),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Hold to speak. Release to pause. Hold again to continue.',
                  ),
                ),
                FilledButton(onPressed: onSubmit, child: const Text('Add')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
