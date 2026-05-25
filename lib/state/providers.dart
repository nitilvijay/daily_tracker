import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

final tasksControllerProvider =
    StateNotifierProvider<TasksController, List<TrackerTask>>((ref) {
      return TasksController(
        storage: ref.read(storageServiceProvider),
        llmService: ref.read(llmServiceProvider),
      );
    });

class TasksController extends StateNotifier<List<TrackerTask>> {
  TasksController({
    required StorageService storage,
    required LlmService llmService,
  }) : _storage = storage,
       _llmService = llmService,
       super(const []);

  final StorageService _storage;
  final LlmService _llmService;

  Future<void> load() async {
    state = _storage.allTasks();
  }

  Future<ParseStatus> addRawInput({
    required String text,
    required String source,
  }) async {
    final result = await _llmService.parseTask(
      text: text,
      defaultDate: DateTime.now(),
      source: source,
    );
    final task = result.task;
    await _storage.putTask(task);
    if (task.syncStatus == 'pending_parse') {
      final queueId = DateTime.now().microsecondsSinceEpoch.toString();
      await _storage.enqueueRawText(
        id: queueId,
        text: text,
        source: source,
        taskId: task.id,
      );
    }
    await load();
    return result.status;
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
      final parsed = result.task;
      final taskId = item['task_id'] as String?;
      if (parsed.syncStatus == 'pending_parse') {
        continue;
      }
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
