import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/goal.dart';
import '../models/task.dart';
import '../services/icon_service.dart';
import '../services/llm_service.dart';
import '../services/storage.dart';
import '../services/voice_service.dart';

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(),
);
final iconServiceProvider = Provider<IconService>((ref) => IconService());
final voiceServiceProvider = Provider<VoiceService>((ref) => VoiceService());

final llmServiceProvider = Provider<LlmService>((ref) {
  String? envEndpoint;
  try {
    envEndpoint = dotenv.maybeGet('GEMINI_PARSE_ENDPOINT');
  } catch (_) {
    envEndpoint = null;
  }
  final endpoint = (envEndpoint?.trim().isNotEmpty ?? false)
      ? envEndpoint!.trim()
      : 'https://example.com/parse';
  return LlmService(
    endpoint: endpoint,
    iconService: ref.read(iconServiceProvider),
  );
});

final connectivityProvider = StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

class GeminiStatusNotifier extends StateNotifier<ParseStatus> {
  GeminiStatusNotifier({required LlmService llmService})
      : _llmService = llmService,
        super(ParseStatus.success) {
    checkStatus();
  }

  final LlmService _llmService;

  Future<void> checkStatus() async {
    final key = await _llmService.readApiKey();
    if (key == null || key.trim().isEmpty) {
      state = ParseStatus.missingApiKey;
    } else {
      state = ParseStatus.success;
    }
  }

  void setStatus(ParseStatus status) {
    state = status;
  }
}

final geminiStatusProvider =
    StateNotifierProvider<GeminiStatusNotifier, ParseStatus>((ref) {
  return GeminiStatusNotifier(llmService: ref.watch(llmServiceProvider));
});

final tasksControllerProvider =
    StateNotifierProvider<TasksController, List<TrackerTask>>((ref) {
  return TasksController(
    storage: ref.read(storageServiceProvider),
    llmService: ref.read(llmServiceProvider),
    ref: ref,
  );
});

final goalsControllerProvider =
    StateNotifierProvider<GoalsController, List<Goal>>((ref) {
  return GoalsController(storage: ref.read(storageServiceProvider));
});

class TasksController extends StateNotifier<List<TrackerTask>> {
  TasksController({
    required StorageService storage,
    required LlmService llmService,
    required Ref ref,
  })  : _storage = storage,
        _llmService = llmService,
        _ref = ref,
        super(const []);

  final StorageService _storage;
  final LlmService _llmService;
  final Ref _ref;

  Future<void> load() async {
    state = _storage.allTasks();
  }

  Future<ParseResult> parseInput({
    required String text,
    required String source,
  }) async {
    final result = await _llmService.parseTask(
      text: text,
      defaultDate: DateTime.now(),
      source: source,
    );
    _ref.read(geminiStatusProvider.notifier).setStatus(result.status);
    return result;
  }

  Future<TrackerTask> saveParsedTask({
    required ParseResult result,
    String? goalId,
  }) async {
    final task = result.task.copyWith(goalId: goalId);
    await _storage.putTask(task);
    if (task.syncStatus == 'pending_parse') {
      final queueId = DateTime.now().microsecondsSinceEpoch.toString();
      await _storage.enqueueRawText(
        id: queueId,
        text: task.rawText,
        source: task.source,
        taskId: task.id,
      );
    }
    await load();
    return task;
  }

  Future<void> updateTask(TrackerTask task) async {
    await _storage.putTask(task);
    await load();
  }

  Future<void> processQueue() async {
    final pending = _storage.pendingQueue();
    for (final item in pending) {
      final text = (item['text'] as String?) ?? '';
      if (text.isEmpty) continue;
      final source = (item['source'] as String?) ?? 'text';
      final result = await _llmService.parseTask(
        text: text,
        defaultDate: DateTime.now(),
        source: source,
      );
      _ref.read(geminiStatusProvider.notifier).setStatus(result.status);
      final parsed = result.task;
      final taskId = item['task_id'] as String?;
      if (parsed.syncStatus == 'pending_parse') continue;
      if (taskId != null && taskId.isNotEmpty) {
        await _storage.deleteTask(taskId);
      }
      await _storage.putTask(parsed);
      await _storage.dequeue((item['id'] as String?) ?? '');
    }
    await load();
  }

  Future<void> deleteTask(String id) async {
    await _storage.deleteTask(id);
    await load();
  }
}

final topCategoriesProvider = Provider<List<String>>((ref) {
  final tasks = ref.watch(tasksControllerProvider);
  if (tasks.isEmpty) return kTaskCategories;

  final counts = <String, int>{};
  for (final task in tasks) {
    counts.update(task.category, (v) => v + 1, ifAbsent: () => 1);
  }

  final sorted = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  final top = sorted.map((e) => e.key).take(8).toList();

  // Ensure default categories are available if not in top
  for (final def in kTaskCategories) {
    if (!top.contains(def) && top.length < 10) {
      top.add(def);
    }
  }

  return top;
});

class GoalsController extends StateNotifier<List<Goal>> {
  GoalsController({required StorageService storage})
      : _storage = storage,
        super(const []);

  final StorageService _storage;

  Future<void> load() async {
    state = _storage.allGoals().map(Goal.fromMap).toList();
  }

  Future<void> addGoal(Goal goal) async {
    await _storage.putGoal(goal.toMap());
    await load();
  }

  Future<void> deleteGoal(String id) async {
    await _storage.deleteGoal(id);
    await load();
  }
}
