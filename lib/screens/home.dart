import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/llm_service.dart';
import '../state/providers.dart';
import '../widgets/composer.dart';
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
  String _transcript = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isListening) {
      await ref.read(voiceServiceProvider).stopListening();
      if (mounted) {
        setState(() => _isListening = false);
      }
    }
    final text = _controller.text.trim().isNotEmpty
        ? _controller.text.trim()
        : _transcript.trim();
    if (text.isEmpty) return;
    final status = await ref
        .read(tasksControllerProvider.notifier)
        .addRawInput(
          text: text,
          source: _transcript.trim().isNotEmpty ? 'voice' : 'text',
        );
    if (!mounted) return;
    if (status == ParseStatus.geminiUnreachable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gemini is not reachable. Saved locally and queued for retry.',
          ),
        ),
      );
    } else if (status == ParseStatus.missingApiKey) {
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
    });
  }

  Future<void> _toggleMic() async {
    final voice = ref.read(voiceServiceProvider);
    if (!_isListening) {
      final ok = await voice.initialize();
      if (!ok || !mounted) return;
      setState(() => _isListening = true);
      await voice.startListening(
        onResult: (value) {
          if (!mounted) return;
          setState(() => _transcript = value);
        },
      );
      return;
    }

    await voice.stopListening();
    if (!mounted) return;
    setState(() => _isListening = false);
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(tasksControllerProvider);
    final iconService = ref.watch(iconServiceProvider);
    final connectivity = ref.watch(connectivityProvider);

    final offline = connectivity.maybeWhen(
      data: (values) => values.contains(ConnectivityResult.none),
      orElse: () => false,
    );

    final pages = [
      DailyView(
        tasks: tasks,
        iconService: iconService,
        onDelete: ref.read(tasksControllerProvider.notifier).deleteTask,
      ),
      WeeklyView(
        tasks: tasks,
        iconService: iconService,
        onDelete: ref.read(tasksControllerProvider.notifier).deleteTask,
      ),
      MonthlyView(tasks: tasks, iconService: iconService),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Tracker'),
        actions: [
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
          Composer(
            controller: _controller,
            transcript: _transcript,
            isListening: _isListening,
            onSubmit: _submit,
            onMicPressed: _toggleMic,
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
