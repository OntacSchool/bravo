enum EventType {
  statusChange,
  logLine,
  fileModified,
  error,
  approvalRequired;

  static EventType fromString(String s) {
    const map = {
      'status_change': EventType.statusChange,
      'log_line': EventType.logLine,
      'file_modified': EventType.fileModified,
      'error': EventType.error,
      'approval_required': EventType.approvalRequired,
    };
    return map[s] ?? EventType.logLine;
  }
}

class TaskEvent {
  const TaskEvent({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.message,
    this.metadata = const {},
  });

  final String id;
  final DateTime timestamp;
  final EventType type;
  final String message;
  final Map<String, String> metadata;

  factory TaskEvent.fromJson(Map<String, dynamic> json) {
    return TaskEvent(
      id: json['id'] as String? ?? '',
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
      type: EventType.fromString(json['type'] as String? ?? 'log_line'),
      message: json['message'] as String? ?? '',
      metadata: (json['metadata'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, v.toString())) ??
          {},
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'type': type.name,
        'message': message,
        'metadata': metadata,
      };
}
