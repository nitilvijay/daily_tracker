import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/goal.dart';
import '../services/llm_service.dart';
import '../state/providers.dart';
import '../widgets/composer.dart';
import '../widgets/goal_progress_card.dart';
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
  final TextEditingController _goalTitleController = TextEditingController();
  final TextEditingController _goalMinutesController = TextEditingController();
  int _tabIndex = 0;
  bool _isListening = false;
  bool _showSummary = false;
  String _transcript = '';
  String _committedTranscript = '';
  DateTime _selectedDate = DateTime.now();

  @override
  void dispose() {
    _controller.dispose();
    _goalTitleController.dispose();
    _goalMinutesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isListening) {
      await _stopVoice();
    }
    final text = _controller.text.trim().isNotEmpty
        ? _controller.text.trim()
        : _transcript.trim();
    if (text.isEmpty) return;

    final parseResult = await ref
        .read(tasksControllerProvider.notifier)
        .parseInput(
          text: text,
          source: _transcript.trim().isNotEmpty ? 'voice' : 'text',
        );

    final goalId = await _showGoalPicker();
    await ref
        .read(tasksControllerProvider.notifier)
        .saveParsedTask(result: parseResult, goalId: goalId);

    if (!mounted) return;
    if (parseResult.status == ParseStatus.geminiUnreachable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gemini is not reachable. Saved locally and queued for retry.',
          ),
        ),
      );
    } else if (parseResult.status == ParseStatus.missingApiKey) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gemini API key missing. Saved locally and queued for retry.',
          ),
        ),
      );
    }

    _controller.clear();
    setState(() {
      _transcript = '';
      _committedTranscript = '';
    });
  }

  Future<String?> _showGoalPicker() async {
    final goals = ref.read(goalsControllerProvider);
    final todayGoals = goals
        .where(
          (g) =>
              g.date.year == _selectedDate.year &&
              g.date.month == _selectedDate.month &&
              g.date.day == _selectedDate.day,
        )
        .toList();
    if (todayGoals.isEmpty || !mounted) return null;
    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Select goal for this entry'),
        children: [
          ...todayGoals.map(
            (g) => SimpleDialogOption(
              onPressed: () => Navigator.pop(context, g.id),
              child: Text(g.title),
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
    setState(() => _isListening = true);
    await voice.startListening(
      onResult: (value) {
        if (!mounted) return;
        setState(() {
          _transcript = value.trim().isEmpty
              ? _committedTranscript
              : '${_committedTranscript.isEmpty ? '' : '$_committedTranscript '}$value'
                    .trim();
        });
      },
    );
  }

  Future<void> _stopVoice() async {
    await ref.read(voiceServiceProvider).stopListening();
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _committedTranscript = _transcript;
    });
  }

  Future<void> _addGoal() async {
    final title = _goalTitleController.text.trim();
    final minutes = int.tryParse(_goalMinutesController.text.trim());
    if (title.isEmpty || minutes == null || minutes <= 0) return;
    await ref
        .read(goalsControllerProvider.notifier)
        .addGoal(
          DailyGoal(
            title: title,
            targetMinutes: minutes,
            date: DateTime(
              _selectedDate.year,
              _selectedDate.month,
              _selectedDate.day,
            ),
          ),
        );
    _goalTitleController.clear();
    _goalMinutesController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(tasksControllerProvider);
    final goals = ref.watch(goalsControllerProvider);
    final iconService = ref.watch(iconServiceProvider);
    final connectivity = ref.watch(connectivityProvider);

    final offline = connectivity.maybeWhen(
      data: (values) => values.contains(ConnectivityResult.none),
      orElse: () => false,
    );
    final dayGoals = goals
        .where(
          (g) =>
              g.date.year == _selectedDate.year &&
              g.date.month == _selectedDate.month &&
              g.date.day == _selectedDate.day,
        )
        .toList();

    int minutesForGoal(DailyGoal goal) {
      return tasks
          .where((t) => t.goalId == goal.id)
          .fold<int>(0, (sum, t) => sum + t.durationMinutes);
    }

    final pages = [
      DailyView(
        tasks: tasks,
        iconService: iconService,
        onDelete: ref.read(tasksControllerProvider.notifier).deleteTask,
        date: _selectedDate,
        showSummary: _showSummary,
      ),
      WeeklyView(
        tasks: tasks,
        iconService: iconService,
        onDelete: ref.read(tasksControllerProvider.notifier).deleteTask,
        showSummary: _showSummary,
      ),
      MonthlyView(
        tasks: tasks,
        iconService: iconService,
        onDelete: ref.read(tasksControllerProvider.notifier).deleteTask,
        showSummary: _showSummary,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Tracker'),
        actions: [
          IconButton(
            onPressed: () => setState(() => _showSummary = !_showSummary),
            icon: Icon(
              _showSummary ? Icons.visibility : Icons.visibility_outlined,
            ),
            tooltip: 'View Summary',
          ),
          if (offline)
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(child: Text('Offline')),
            ),
          IconButton(
            onPressed: ref.read(tasksControllerProvider.notifier).processQueue,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: Column(
        children: [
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _goalTitleController,
                    decoration: const InputDecoration(
                      hintText: 'Daily goal (e.g. Agentic AI course)',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 80,
                  child: TextField(
                    controller: _goalMinutesController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'min'),
                  ),
                ),
                IconButton(
                  onPressed: _addGoal,
                  icon: const Icon(Icons.add_task),
                ),
              ],
            ),
          ),
          if (dayGoals.isNotEmpty)
            SizedBox(
              height: 120,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: dayGoals
                    .map(
                      (g) => SizedBox(
                        width: 260,
                        child: GoalProgressCard(
                          goal: g,
                          currentMinutes: minutesForGoal(g),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          Composer(
            controller: _controller,
            transcript: _transcript,
            isListening: _isListening,
            onSubmit: _submit,
            onMicHoldStart: _startVoice,
            onMicHoldEnd: _stopVoice,
          ),
          Expanded(child: pages[_tabIndex]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (value) => setState(() => _tabIndex = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today), label: 'Daily'),
          NavigationDestination(icon: Icon(Icons.view_week), label: 'Weekly'),
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'Monthly',
          ),
        ],
      ),
    );
  }
}
