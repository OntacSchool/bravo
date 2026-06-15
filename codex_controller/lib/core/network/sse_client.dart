import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import '../models/task_event.dart';

class SseClient {
  SseClient(this._dio);

  final Dio _dio;

  Stream<TaskEvent> observeTaskEvents(
    String taskId, {
    String? lastEventId,
  }) async* {
    final headers = <String, dynamic>{
      'Accept': 'text/event-stream',
      'Cache-Control': 'no-cache',
    };
    if (lastEventId != null) {
      headers['Last-Event-ID'] = lastEventId;
    }

    String? buffer;
    int retries = 0;
    const maxRetries = 3;

    while (retries <= maxRetries) {
      try {
        final response = await _dio.get<ResponseBody>(
          '/v1/codex/tasks/$taskId/events',
          options: Options(
            headers: headers,
            responseType: ResponseType.stream,
            receiveTimeout: Duration.zero,
          ),
        );

        buffer = '';
        await for (final chunk in response.data!.stream) {
          final text = utf8.decode(chunk);
          buffer = (buffer ?? '') + text;

          while (buffer!.contains('\n\n')) {
            final idx = buffer.indexOf('\n\n');
            final block = buffer.substring(0, idx);
            buffer = buffer.substring(idx + 2);

            String? eventId;
            String? eventType;
            final dataLines = <String>[];

            for (final line in block.split('\n')) {
              if (line.startsWith('id:')) {
                eventId = line.substring(3).trim();
              } else if (line.startsWith('event:')) {
                eventType = line.substring(6).trim();
              } else if (line.startsWith('data:')) {
                dataLines.add(line.substring(5).trim());
              }
            }

            if (dataLines.isNotEmpty) {
              final data = dataLines.join('\n');
              try {
                final json = jsonDecode(data) as Map<String, dynamic>;
                if (eventId != null) {
                  headers['Last-Event-ID'] = eventId;
                }
                yield TaskEvent.fromJson({
                  ...json,
                  if (eventType != null) 'type': eventType,
                  if (eventId != null) 'id': eventId,
                });
              } catch (_) {
                // skip malformed events
              }
            }
          }
        }
        return; // stream closed normally
      } on DioException catch (e) {
        if (e.type == DioExceptionType.cancel) return;
        retries++;
        if (retries > maxRetries) rethrow;
        await Future.delayed(Duration(seconds: 1 << (retries - 1)));
      }
    }
  }
}
