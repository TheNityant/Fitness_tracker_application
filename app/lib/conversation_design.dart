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
                SelectableText(text, style: const TextStyle(height: 1.5)),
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
