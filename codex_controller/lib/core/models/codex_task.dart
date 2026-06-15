import 'file_change.dart';
import 'task_event.dart';

enum TaskStatus {
  queued,
  running,
  awaitingApproval,
  completed,
  failed,
  cancelled;

  bool get isTerminal =>
      this == completed || this == failed || this == cancelled;
  bool get requiresAction => this == awaitingApproval;
  bool get isActive => this == queued || this == running;

  static TaskStatus fromString(String s) {
    const map = {
      'queued': TaskStatus.queued,
      'running': TaskStatus.running,
      'awaiting_approval': TaskStatus.awaitingApproval,
      'awaitingApproval': TaskStatus.awaitingApproval,
      'completed': TaskStatus.completed,
      'failed': TaskStatus.failed,
      'cancelled': TaskStatus.cancelled,
    };
    return map[s] ?? TaskStatus.queued;
  }

  String get label {
    switch (this) {
      case TaskStatus.queued:
        return '대기 중';
      case TaskStatus.running:
        return '실행 중';
      case TaskStatus.awaitingApproval:
        return '승인 필요';
      case TaskStatus.completed:
        return '완료';
      case TaskStatus.failed:
        return '실패';
      case TaskStatus.cancelled:
        return '취소됨';
    }
  }
}

class CodexTask {
  const CodexTask({
    required this.id,
    required this.instructions,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.repository,
    this.branch,
    this.progress,
    this.fileChanges = const [],
    this.eventLog = const [],
    this.summary,
  });

  final String id;
  final String instructions;
  final TaskStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? repository;
  final String? branch;
  final double? progress;
  final List<FileChange> fileChanges;
  final List<TaskEvent> eventLog;
  final String? summary;

  CodexTask copyWith({
    String? id,
    String? instructions,
    TaskStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? repository,
    String? branch,
    double? progress,
    List<FileChange>? fileChanges,
    List<TaskEvent>? eventLog,
    String? summary,
  }) {
    return CodexTask(
      id: id ?? this.id,
      instructions: instructions ?? this.instructions,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      repository: repository ?? this.repository,
      branch: branch ?? this.branch,
      progress: progress ?? this.progress,
      fileChanges: fileChanges ?? this.fileChanges,
      eventLog: eventLog ?? this.eventLog,
      summary: summary ?? this.summary,
    );
  }

  factory CodexTask.fromJson(Map<String, dynamic> json) {
    return CodexTask(
      id: json['id'] as String,
      instructions: json['instructions'] as String,
      status: TaskStatus.fromString(json['status'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      repository: json['repository'] as String?,
      branch: json['branch'] as String?,
      progress: (json['progress'] as num?)?.toDouble(),
      fileChanges: (json['file_changes'] as List<dynamic>?)
              ?.map((e) => FileChange.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      summary: json['summary'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'instructions': instructions,
        'status': status.name,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        if (repository != null) 'repository': repository,
        if (branch != null) 'branch': branch,
        if (progress != null) 'progress': progress,
        'file_changes': fileChanges.map((e) => e.toJson()).toList(),
        if (summary != null) 'summary': summary,
      };
}
