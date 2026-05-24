import 'package:flutter/material.dart';

class Composer extends StatelessWidget {
  const Composer({
    super.key,
    required this.controller,
    required this.transcript,
    required this.isListening,
    required this.onSubmit,
    required this.onMicPressed,
  });

  final TextEditingController controller;
  final String transcript;
  final bool isListening;
  final VoidCallback onSubmit;
  final VoidCallback onMicPressed;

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
                hintText: 'What did you do?',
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
                IconButton(
                  onPressed: onMicPressed,
                  icon: Icon(isListening ? Icons.mic : Icons.mic_none),
                ),
                const Spacer(),
                FilledButton(onPressed: onSubmit, child: const Text('Add')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
