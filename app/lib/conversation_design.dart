import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'design.dart';
import 'chat_actions.dart';

/// Quiet, nonmoving wallpapers keep long conversations easy to read.
class ConversationBackdrop extends StatelessWidget {
  final String motif;
  final Widget child;
  const ConversationBackdrop({
    super.key,
    required this.motif,
    required this.child,
  });
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      IgnorePointer(
        child: CustomPaint(painter: _Wallpaper(accent(context), motif)),
      ),
      child,
    ],
  );
}

class _Wallpaper extends CustomPainter {
  final Color color;
  final String motif;
  const _Wallpaper(this.color, this.motif);
  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color.withValues(alpha: .065)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (double y = 28; y < size.height; y += 104) {
      for (double x = 24; x < size.width; x += 98) {
        if (motif == 'rest') {
          canvas.drawArc(
            Rect.fromCircle(center: Offset(x, y), radius: 15),
            .4,
            math.pi * 1.4,
            false,
            line,
          );
        } else if (motif == 'move') {
          canvas.drawPath(
            Path()
              ..moveTo(x, y + 8)
              ..lineTo(x + 9, y - 8)
              ..lineTo(x + 18, y + 8),
            line,
          );
          canvas.drawCircle(Offset(x + 9, y + 20), 2, line);
        } else {
          canvas.drawCircle(Offset(x, y), 13, line);
          canvas.drawCircle(Offset(x + 18, y + 12), 8, line);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Wallpaper oldDelegate) =>
      oldDelegate.color != color || oldDelegate.motif != motif;
}

class MessageBubble extends StatelessWidget {
  final String name, text;
  final bool mine;
  final String? timestamp, status;
  final String image;
  final VoidCallback? onShare;
  final VoidCallback? onDelete;
  const MessageBubble({
    super.key,
    required this.name,
    required this.text,
    required this.mine,
    this.image = '',
    this.onShare,
    this.timestamp,
    this.status,
    this.onDelete,
  });
  @override
  Widget build(BuildContext context) {
    final time = DateTime.tryParse(timestamp ?? '')?.toLocal();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: .9,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            decoration: BoxDecoration(
              color: mine
                  ? Color.alphaBlend(
                      accent(context).withValues(alpha: .16),
                      ink,
                    )
                  : card,
              border: Border.all(
                color: mine
                    ? accent(context).withValues(alpha: .22)
                    : Colors.white10,
              ),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(mine ? 18 : 4),
                bottomRight: Radius.circular(mine ? 4 : 18),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: TextStyle(
                          color: mine ? accent(context) : muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (onDelete != null || onShare != null)
                      PopupMenuButton<String>(
                        tooltip: 'Message options',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.more_horiz, size: 18),
                        onSelected: (value) {
                          if (value == 'share') {
                            onShare?.call();
                          } else {
                            onDelete?.call();
                          }
                        },
                        itemBuilder: (_) => [
                          if (onShare != null)
                            const PopupMenuItem(
                              value: 'share',
                              child: Text('Share to a circle'),
                            ),
                          if (onDelete != null)
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete message'),
                            ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (image.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: chatPhoto(image),
                  ),
                FormattedReply(text: text),
                if (time != null || status != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    status ??
                        '${time!.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: muted, fontSize: 10),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps structured replies readable on narrow screens while preserving selection.
class FormattedReply extends StatelessWidget {
  final String text;
  const FormattedReply({super.key, required this.text});
  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');
    final widgets = <Widget>[];
    final ordinary = <String>[];
    final structured = <String>[];
    var fenced = false;
    void flushOrdinary() {
      if (ordinary.isNotEmpty) {
        widgets.add(
          SelectableText(
            ordinary.join('\n'),
            style: const TextStyle(height: 1.5),
          ),
        );
        ordinary.clear();
      }
    }

    void flushStructured() {
      if (structured.isEmpty) return;
      final rows = structured.map((line) {
        var parts = line.trim().split('|');
        if (parts.isNotEmpty && parts.first.trim().isEmpty) {
          parts = parts.sublist(1);
        }
        if (parts.isNotEmpty && parts.last.trim().isEmpty) {
          parts = parts.sublist(0, parts.length - 1);
        }
        return parts.map((part) => part.trim()).toList();
      }).toList();
      final isTable =
          rows.length > 1 &&
          rows[0].length > 1 &&
          rows[1].length == rows[0].length &&
          rows[1].every((cell) => RegExp(r'^:?-{3,}:?$').hasMatch(cell)) &&
          rows.every((row) => row.length == rows[0].length);
      if (isTable) {
        String clean(String value) => value.replaceAll('**', '');
        Widget cell(String value, {bool heading = false}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: SelectableText(
            clean(value),
            style: TextStyle(
              height: 1.4,
              fontWeight: heading ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        );
        if (rows.first.length <= 3) {
          widgets.add(
            Table(
              defaultColumnWidth: const FlexColumnWidth(),
              border: const TableBorder(
                horizontalInside: BorderSide(color: Colors.white24),
              ),
              children: [
                TableRow(
                  children: rows.first
                      .map((x) => cell(x, heading: true))
                      .toList(),
                ),
                for (final row in rows.skip(2))
                  TableRow(children: row.map((x) => cell(x)).toList()),
              ],
            ),
          );
        } else {
          for (final row in rows.skip(2)) {
            widgets.add(
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.white24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < row.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: SelectableText.rich(
                          TextSpan(
                            style: DefaultTextStyle.of(
                              context,
                            ).style.copyWith(height: 1.4),
                            children: [
                              TextSpan(
                                text: '${clean(rows.first[i])}: ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextSpan(text: clean(row[i])),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }
        }
      } else {
        widgets.add(
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText(
              structured.join('\n'),
              style: const TextStyle(fontFamily: 'monospace', height: 1.5),
            ),
          ),
        );
      }
      structured.clear();
    }

    for (final line in lines) {
      if (line.trimLeft().startsWith('```')) {
        if (fenced) {
          flushStructured();
          fenced = false;
        } else {
          flushOrdinary();
          flushStructured();
          fenced = true;
        }
      } else if (fenced || line.trimLeft().startsWith('|')) {
        flushOrdinary();
        structured.add(line);
      } else {
        flushStructured();
        ordinary.add(line);
      }
    }
    flushStructured();
    flushOrdinary();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }
}
