import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/auth_state.dart';
import '../models/codex_task.dart';
import '../models/task_event.dart';
import '../network/sse_client.dart';

class CreateTaskRequest {
  const CreateTaskRequest({
    required this.instructions,
    this.repository,
    this.branch,
    this.environment = 'sandbox',
  });

  final String instructions;
  final String? repository;
  final String? branch;
  final String environment;

  Map<String, dynamic> toJson() => {
        'instructions': instructions,
        if (repository != null) 'repository': repository,
        if (branch != null) 'branch': branch,
        'environment': environment,
      };
}

class TaskRepository {
  TaskRepository(this._dio, this._sse);

  final Dio _dio;
  final SseClient _sse;

  Future<List<CodexTask>> listTasks({String? status}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v1/codex/tasks',
      queryParameters: {
        if (status != null) 'status': status,
        'limit': 50,
      },
    );
    final items = response.data!['data'] as List<dynamic>;
    return items
        .map((e) => CodexTask.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CodexTask> getTask(String taskId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/v1/codex/tasks/$taskId',
    );
    return CodexTask.fromJson(response.data!);
  }

  Future<CodexTask> createTask(CreateTaskRequest request) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/v1/codex/tasks',
      data: request.toJson(),
    );
    return CodexTask.fromJson(response.data!);
  }

  Future<CodexTask> submitDecision({
    required String taskId,
    required bool approved,
    String? comment,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/v1/codex/tasks/$taskId/approve',
      data: {
        'decision': approved ? 'approve' : 'reject',
        if (comment != null) 'comment': comment,
      },
    );
    return CodexTask.fromJson(response.data!);
  }

  Future<CodexTask> cancelTask(String taskId) async {
    final response = await _dio.delete<Map<String, dynamic>>(
      '/v1/codex/tasks/$taskId',
    );
    return CodexTask.fromJson(response.data!);
  }

  Future<void> updateFcmToken(String token) async {
    await _dio.post('/v1/codex/fcm-token', data: {'token': token});
  }

  Stream<TaskEvent> observeTaskEvents(String taskId) =>
      _sse.observeTaskEvents(taskId);
}

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  final dio = ref.read(dioProvider);
  return TaskRepository(dio, SseClient(dio));
});
