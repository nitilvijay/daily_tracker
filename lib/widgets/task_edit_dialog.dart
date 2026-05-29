import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../state/providers.dart';

class TaskEditDialog extends ConsumerStatefulWidget {
  const TaskEditDialog({super.key, required this.task});

  final TrackerTask task;

  @override
  ConsumerState<TaskEditDialog> createState() => _TaskEditDialogState();
}

class _TaskEditDialogState extends ConsumerState<TaskEditDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _summaryController;
  late final TextEditingController _durationController;
  late final TextEditingController _categoryController;
  late DateTime _date;
  late TimeOfDay? _startTime;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _summaryController = TextEditingController(text: widget.task.summary);
    _durationController =
        TextEditingController(text: widget.task.durationMinutes.toString());
    _categoryController = TextEditingController(text: widget.task.category);
    _date = widget.task.date;
    _startTime = widget.task.startTime;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _summaryController.dispose();
    _durationController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) {
      setState(() => _startTime = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final topCategories = ref.watch(topCategoriesProvider);

    return AlertDialog(
      title: const Text('Edit Task'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: _summaryController,
              decoration: const InputDecoration(labelText: 'Summary'),
              maxLines: 2,
            ),
            TextField(
              controller: _durationController,
              decoration: const InputDecoration(labelText: 'Duration (min)'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _categoryController,
              decoration: const InputDecoration(
                labelText: 'Category',
                hintText: 'e.g. Internship, Client meeting',
              ),
            ),
            const SizedBox(height: 8),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Frequently used categories:',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 4),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: topCategories.map((c) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ActionChip(
                      label: Text(c),
                      onPressed: () {
                        setState(() => _categoryController.text = c);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Date'),
              subtitle: Text(DateFormat('EEE, MMM d, yyyy').format(_date)),
              trailing: const Icon(Icons.calendar_today),
              onTap: _selectDate,
            ),
            ListTile(
              title: const Text('Start Time'),
              subtitle: Text(
                _startTime == null
                    ? 'Not set'
                    : '${_startTime!.hour.toString().padLeft(2, '0')}:${_startTime!.minute.toString().padLeft(2, '0')}',
              ),
              trailing: const Icon(Icons.access_time),
              onTap: _selectTime,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final duration = int.tryParse(_durationController.text) ?? 0;
            final updatedTask = widget.task.copyWith(
              title: _titleController.text,
              summary: _summaryController.text,
              durationMinutes: duration,
              category: _categoryController.text.trim(),
              date: _date,
              startTime: _startTime,
              updatedAt: DateTime.now(),
            );
            Navigator.pop(context, updatedTask);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
