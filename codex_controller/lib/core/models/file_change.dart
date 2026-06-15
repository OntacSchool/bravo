enum ChangeType {
  added,
  modified,
  deleted;

  static ChangeType fromString(String s) {
    return ChangeType.values.firstWhere(
      (e) => e.name == s,
      orElse: () => ChangeType.modified,
    );
  }
}

enum DiffLineType { context, added, removed }

class DiffLine {
  const DiffLine({
    required this.type,
    required this.content,
    this.oldLineNumber,
    this.newLineNumber,
  });

  final DiffLineType type;
  final String content;
  final int? oldLineNumber;
  final int? newLineNumber;

  factory DiffLine.fromJson(Map<String, dynamic> json) {
    return DiffLine(
      type: DiffLineType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => DiffLineType.context,
      ),
      content: json['content'] as String,
      oldLineNumber: json['old_line_number'] as int?,
      newLineNumber: json['new_line_number'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': type.name,
        'content': content,
        if (oldLineNumber != null) 'old_line_number': oldLineNumber,
        if (newLineNumber != null) 'new_line_number': newLineNumber,
      };
}

class DiffHunk {
  const DiffHunk({
    required this.oldStart,
    required this.newStart,
    required this.lines,
  });

  final int oldStart;
  final int newStart;
  final List<DiffLine> lines;

  factory DiffHunk.fromJson(Map<String, dynamic> json) {
    return DiffHunk(
      oldStart: json['old_start'] as int,
      newStart: json['new_start'] as int,
      lines: (json['lines'] as List<dynamic>)
          .map((e) => DiffLine.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'old_start': oldStart,
        'new_start': newStart,
        'lines': lines.map((e) => e.toJson()).toList(),
      };
}

class FileChange {
  const FileChange({
    required this.path,
    required this.changeType,
    required this.linesAdded,
    required this.linesRemoved,
    required this.hunks,
  });

  final String path;
  final ChangeType changeType;
  final int linesAdded;
  final int linesRemoved;
  final List<DiffHunk> hunks;

  String get filename => path.split('/').last;

  factory FileChange.fromJson(Map<String, dynamic> json) {
    return FileChange(
      path: json['path'] as String,
      changeType: ChangeType.fromString(json['change_type'] as String),
      linesAdded: json['lines_added'] as int? ?? 0,
      linesRemoved: json['lines_removed'] as int? ?? 0,
      hunks: (json['hunks'] as List<dynamic>?)
              ?.map((e) => DiffHunk.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        'path': path,
        'change_type': changeType.name,
        'lines_added': linesAdded,
        'lines_removed': linesRemoved,
        'hunks': hunks.map((e) => e.toJson()).toList(),
      };
}
