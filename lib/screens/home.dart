import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/goal.dart';
import '../models/task.dart';
import '../services/duration_formatter.dart';
import '../services/llm_service.dart';
import '../state/providers.dart';
import '../widgets/composer.dart';
import '../widgets/goal_progress_card.dart';
import '../widgets/task_edit_dialog.dart';
import 'daily_view.dart';
import 'monthly_view.dart';
import 'weekly_view.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _controller = TextEditingController();

  int _tabIndex = 0;
  bool _isListening = false;
  String _voiceSessionBaseText = '';
  bool _usedVoiceInCurrentEntry = false;
  bool _acceptVoiceUpdates = false;
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _editTask(TrackerTask task) async {
    final updated = await showDialog<TrackerTask>(
      context: context,
      builder: (context) => TaskEditDialog(task: task),
    );
    if (updated != null) {
      await ref.read(tasksControllerProvider.notifier).updateTask(updated);
    }
  }

  Future<void> _submit() async {
    if (_isListening) {
      await _stopVoice();
    }
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final parseResult =
        await ref.read(tasksControllerProvider.notifier).parseInput(
              text: text,
              source: _usedVoiceInCurrentEntry ? 'voice' : 'text',
            );

    final goalId = await _showGoalPicker();
    final task = await ref.read(tasksControllerProvider.notifier).saveParsedTask(
          result: parseResult,
          goalId: goalId,
        );

    if (mounted && parseResult.status == ParseStatus.success) {
      await _editTask(task);
    }

    if (!mounted) return;
    if (parseResult.status == ParseStatus.geminiUnreachable) {
      final statusText = parseResult.httpStatus == null
          ? 'no_http_status'
          : parseResult.httpStatus.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gemini unreachable (HTTP $statusText). ${parseResult.errorDetail ?? 'Unknown error'}. Saved locally and queued for retry.',
          ),
        ),
      );
    } else if (parseResult.status == ParseStatus.missingApiKey) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gemini API key missing. ${parseResult.errorDetail ?? ''} Saved locally and queued for retry.',
          ),
        ),
      );
    }

    _clearTranscriptAndInput();
  }

  Future<String?> _showGoalPicker() async {
    final goals = ref.read(goalsControllerProvider);
    final applicableGoals = goals.where((g) {
      if (g.type == GoalType.daily) {
        return g.date.year == _selectedDate.year &&
            g.date.month == _selectedDate.month &&
            g.date.day == _selectedDate.day;
      } else {
        return true;
      }
    }).toList();

    if (applicableGoals.isEmpty || !mounted) return null;

    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Select goal for this entry'),
        children: [
          ...applicableGoals.map(
            (g) => SimpleDialogOption(
              onPressed: () => Navigator.pop(context, g.id),
              child: Text(
                '${g.title} (${g.type == GoalType.daily ? 'Daily' : 'Sustained'})',
              ),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('No goal'),
          ),
        ],
      ),
    );
  }

  Future<void> _startVoice() async {
    final voice = ref.read(voiceServiceProvider);
    final ok = await voice.initialize();
    if (!ok || !mounted) return;

    setState(() {
      _isListening = true;
      _usedVoiceInCurrentEntry = true;
      _voiceSessionBaseText = _controller.text.trim();
      _acceptVoiceUpdates = true;
    });

    await voice.startListening(
      onResult: (value) {
        if (!mounted || !_isListening || !_acceptVoiceUpdates) return;
        final combined = value.trim().isEmpty
            ? _voiceSessionBaseText
            : '${_voiceSessionBaseText.isEmpty ? '' : '$_voiceSessionBaseText '}$value'
                .trim();

        _controller.value = TextEditingValue(
          text: combined,
          selection: TextSelection.collapsed(offset: combined.length),
        );
      },
    );
  }

  Future<void> _stopVoice() async {
    setState(() {
      _isListening = false;
      _acceptVoiceUpdates = false;
      _voiceSessionBaseText = _controller.text.trim();
    });
    await ref.read(voiceServiceProvider).stopListening();
  }

  void _clearTranscriptAndInput() {
    _controller.clear();
    setState(() {
      _voiceSessionBaseText = '';
      _usedVoiceInCurrentEntry = false;
      _acceptVoiceUpdates = false;
    });
  }

  void _onManualTextEdit(String _) {
    if (_isListening) {
      setState(() {
        _acceptVoiceUpdates = false;
      });
    }
  }

  void _onTextTap() {
    if (_isListening) {
      setState(() {
        _acceptVoiceUpdates = false;
      });
    }
  }

  Future<void> _showAddGoalDialog() async {
    final titleController = TextEditingController();
    final minutesController = TextEditingController();
    GoalType selectedType = GoalType.daily;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Set a New Goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<GoalType>(
                segments: const [
                  ButtonSegment(value: GoalType.daily, label: Text('Daily')),
                  ButtonSegment(
                      value: GoalType.sustained, label: Text('Sustained')),
                ],
                selected: {selectedType},
                onSelectionChanged: (val) =>
                    setDialogState(() => selectedType = val.first),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Goal Title',
                  hintText: 'e.g. Study AI',
                  prefixIcon: Icon(Icons.title),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: minutesController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Target Minutes',
                  hintText: 'e.g. 60',
                  prefixIcon: Icon(Icons.timer_outlined),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final title = titleController.text.trim();
                final minutes = int.tryParse(minutesController.text.trim());
                if (title.isNotEmpty && minutes != null && minutes > 0) {
                  await ref.read(goalsControllerProvider.notifier).addGoal(
                        Goal(
                          title: title,
                          targetMinutes: minutes,
                          type: selectedType,
                          date: DateTime(
                            _selectedDate.year,
                            _selectedDate.month,
                            _selectedDate.day,
                          ),
                        ),
                      );
                  if (mounted) Navigator.pop(context);
                }
              },
              child: const Text('Add Goal'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showGoalsDetailDialog(
      List<Goal> goals, List<TrackerTask> tasks) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Goal Progress Details'),
        content: SizedBox(
          width: double.maxFinite,
          child: goals.isEmpty
              ? const Text('No goals set for this period.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: goals.length,
                  itemBuilder: (context, index) {
                    final g = goals[index];
                    int currentMinutes = tasks
                        .where((t) =>
                            t.goalId == g.id &&
                            t.date.year == _selectedDate.year &&
                            t.date.month == _selectedDate.month &&
                            t.date.day == _selectedDate.day)
                        .fold<int>(0, (sum, t) => sum + t.durationMinutes);

                    return GoalProgressCard(
                      goal: g,
                      currentMinutes: currentMinutes,
                      onDelete: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Delete Goal'),
                            content: Text(
                                'Are you sure you want to delete "${g.title}"?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                style: TextButton.styleFrom(
                                    foregroundColor: Colors.red),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true && mounted) {
                          await ref
                              .read(goalsControllerProvider.notifier)
                              .deleteGoal(g.id);
                          if (mounted) Navigator.pop(context);
                        }
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _showApiKeyDialog() async {
    final llmService = ref.read(llmServiceProvider);
    final currentKey = await llmService.readApiKey() ?? '';
    final controller = TextEditingController(text: currentKey);

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gemini API Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your Gemini API key to enable AI task parsing.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'API Key',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.key),
              ),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await llmService.saveApiKey(controller.text.trim());
              // Refresh the status immediately
              ref.read(geminiStatusProvider.notifier).checkStatus();
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('API Key saved successfully')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(tasksControllerProvider);
    final goals = ref.watch(goalsControllerProvider);
    final iconService = ref.watch(iconServiceProvider);
    final connectivity = ref.watch(connectivityProvider);
    final geminiStatus = ref.watch(geminiStatusProvider);

    final offline = connectivity.maybeWhen(
      data: (values) => values.contains(ConnectivityResult.none),
      orElse: () => false,
    );

    final applicableGoals = goals.where((g) {
      if (g.type == GoalType.daily) {
        return g.date.year == _selectedDate.year &&
            g.date.month == _selectedDate.month &&
            g.date.day == _selectedDate.day;
      } else {
        return true;
      }
    }).toList();

    int minutesForGoal(Goal goal) {
      return tasks
          .where((t) =>
              t.goalId == goal.id &&
              t.date.year == _selectedDate.year &&
              t.date.month == _selectedDate.month &&
              t.date.day == _selectedDate.day)
          .fold<int>(0, (sum, t) => sum + t.durationMinutes);
    }

    final totalTarget =
        applicableGoals.fold<int>(0, (sum, g) => sum + g.targetMinutes);
    final totalCurrent =
        applicableGoals.fold<int>(0, (sum, g) => sum + minutesForGoal(g));
    final totalProgress =
        totalTarget > 0 ? (totalCurrent / totalTarget).clamp(0.0, 1.0) : 0.0;

    final displayPages = [
      DailyView(
        tasks: tasks,
        iconService: iconService,
        onEdit: _editTask,
        onDelete: ref.read(tasksControllerProvider.notifier).deleteTask,
        date: _selectedDate,
      ),
      WeeklyView(
        tasks: tasks,
        iconService: iconService,
        onEdit: _editTask,
        onDelete: ref.read(tasksControllerProvider.notifier).deleteTask,
      ),
      MonthlyView(
        tasks: tasks,
        iconService: iconService,
        onEdit: _editTask,
        onDelete: ref.read(tasksControllerProvider.notifier).deleteTask,
      ),
    ];

    Widget buildGeminiIndicator() {
      Color color;
      String tooltip;

      switch (geminiStatus) {
        case ParseStatus.success:
          color = Colors.green;
          tooltip = 'Gemini Connected';
        case ParseStatus.missingApiKey:
          color = Colors.orange;
          tooltip = 'Gemini API Key Missing';
        case ParseStatus.geminiUnreachable:
          color = Colors.red;
          tooltip = 'Gemini Unreachable';
      }

      return GestureDetector(
        onTap: _showApiKeyDialog,
        child: Tooltip(
          message: '$tooltip (Tap to set key)',
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              'G',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_tabIndex == 0 ? 'Log Task' : 'View Tasks'),
        actions: [
          IconButton(
            onPressed: _showAddGoalDialog,
            icon: const Icon(Icons.add_task),
            tooltip: 'Set Goal',
          ),
          const SizedBox(width: 8),
          buildGeminiIndicator(),
          if (offline)
            const Padding(
              padding: EdgeInsets.only(left: 8, right: 12),
              child: Center(child: Text('Offline')),
            ),
          IconButton(
            onPressed: ref.read(tasksControllerProvider.notifier).processQueue,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: _tabIndex == 0
          ? Column(
              children: [
                // Top: Date Navigation
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Text(
                        DateFormat('EEE, MMM d').format(_selectedDate),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => setState(
                          () => _selectedDate = _selectedDate.subtract(
                            const Duration(days: 1),
                          ),
                        ),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      IconButton(
                        onPressed: () => setState(
                          () => _selectedDate = _selectedDate.add(
                            const Duration(days: 1),
                          ),
                        ),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
                if (applicableGoals.isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: InkWell(
                      onTap: () =>
                          _showGoalsDetailDialog(applicableGoals, tasks),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .primaryContainer
                              .withOpacity(0.4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                Theme.of(context).colorScheme.primaryContainer,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Daily Progress',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${(totalProgress * 100).toInt()}%',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(
                                          color: Theme.of(context).primaryColor,
                                          fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: totalProgress,
                                minHeight: 10,
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withOpacity(0.1),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${applicableGoals.length} goals active • ${formatDuration(totalCurrent)} of ${formatDuration(totalTarget)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                // Middle: Task Input Centered
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TaskInputField(
                    controller: _controller,
                    onSubmit: _submit,
                    onClear: _clearTranscriptAndInput,
                    onTextChanged: _onManualTextEdit,
                    onTextTap: _onTextTap,
                  ),
                ),
                const Spacer(),
                // Bottom: Voice Mic Button
                VoiceInputButton(
                  isListening: _isListening,
                  onMicHoldStart: _startVoice,
                  onMicHoldEnd: _stopVoice,
                ),
              ],
            )
          : Column(
              children: [
                if (_tabIndex == 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Text(
                          DateFormat('EEE, MMM d').format(_selectedDate),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => setState(
                            () => _selectedDate = _selectedDate.subtract(
                              const Duration(days: 1),
                            ),
                          ),
                          icon: const Icon(Icons.chevron_left),
                        ),
                        IconButton(
                          onPressed: () => setState(
                            () => _selectedDate = _selectedDate.add(
                              const Duration(days: 1),
                            ),
                          ),
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ),
                Expanded(child: displayPages[_tabIndex - 1]),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (value) => setState(() => _tabIndex = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.edit_note), label: 'Log'),
          NavigationDestination(icon: Icon(Icons.today), label: 'Daily'),
          NavigationDestination(icon: Icon(Icons.view_week), label: 'Weekly'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month), label: 'Monthly'),
        ],
      ),
    );
  }
}
