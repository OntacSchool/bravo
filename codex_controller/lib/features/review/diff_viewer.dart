import 'package:flutter/material.dart';
import '../../core/models/file_change.dart';

class DiffViewer extends StatelessWidget {
  const DiffViewer({super.key, required this.hunk});

  final DiffHunk hunk;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final addedBg = Colors.green.withValues(alpha:0.15);
    final removedBg = Colors.red.withValues(alpha:0.15);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hunk header
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          color: theme.colorScheme.surfaceContainerHighest,
          child: Text(
            '@@ -${hunk.oldStart} +${hunk.newStart} @@',
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ),
        // Lines
        ...hunk.lines.map((line) {
          final bg = switch (line.type) {
            DiffLineType.added => addedBg,
            DiffLineType.removed => removedBg,
            DiffLineType.context => Colors.transparent,
          };
          final textColor = switch (line.type) {
            DiffLineType.added => Colors.green.shade700,
            DiffLineType.removed => Colors.red.shade700,
            DiffLineType.context => theme.colorScheme.onSurface,
          };
          final prefix = switch (line.type) {
            DiffLineType.added => '+',
            DiffLineType.removed => '-',
            DiffLineType.context => ' ',
          };

          return Container(
            color: bg,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Line numbers
                SizedBox(
                  width: 72,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 2),
                    child: Text(
                      '${line.oldLineNumber?.toString() ?? '  '} ${line.newLineNumber?.toString() ?? '  '}',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ),
                ),
                // Prefix symbol
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    prefix,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // Content
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        line.content,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class FileChangeSummary extends StatelessWidget {
  const FileChangeSummary({super.key, required this.fileChange});

  final FileChange fileChange;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: fileChange.hunks.length,
      itemBuilder: (_, i) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: DiffViewer(hunk: fileChange.hunks[i]),
      ),
    );
  }
}
