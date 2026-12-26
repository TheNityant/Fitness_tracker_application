import 'dart:convert';
import 'package:flutter/material.dart';
import 'store.dart';
import 'api.dart';
import 'model.dart';
import 'design.dart';
import 'photo_picker.dart';

Widget chatPhoto(String photo, {double size = 160}) => ClipRRect(
  borderRadius: BorderRadius.circular(12),
  child: Image.memory(
    base64Decode(photo.split(',').last),
    width: size,
    height: size,
    fit: BoxFit.contain,
    gaplessPlayback: true,
  ),
);

class ChatAttachment extends StatelessWidget {
  final String image;
  final VoidCallback? onRemove;
  const ChatAttachment({super.key, required this.image, this.onRemove});
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: InputChip(
      avatar: const Icon(Icons.image_outlined, size: 18),
      label: const Text('Photo attached'),
      onDeleted: onRemove,
      deleteButtonTooltipMessage: 'Remove attachment',
      onPressed: () => showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          content: chatPhoto(image, size: 256),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<String?> attachChatPhoto(
  BuildContext context,
  AppStore store, {
  bool ai = false,
}) async {
  if (ai && store.prefs.getBool('${store.prefix}photo_notice') != true) {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Attach a photo'),
        content: const Text(
          'Photos are saved in this private conversation. Lightning cannot see or interpret them. Describe the relevant details in your message for a text reply.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Choose photo'),
          ),
        ],
      ),
    );
    if (yes != true) return null;
    await store.prefs.setBool('${store.prefix}photo_notice', true);
  }
  return PhotoPicker().pickChat();
}

Future<void> forwardToCircle(
  BuildContext context,
  AppStore store,
  String text, {
  String image = '',
}) async {
  await attempt(context, () async {
    await store.loadCircles();
    if (!context.mounted) return;
    if (store.circles.isEmpty) {
      message(context, 'Create or join a circle to share this reply.');
      return;
    }
    final target = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Share to a circle')),
            for (final circle in store.circles)
              ListTile(
                leading: const Icon(Icons.people_outline),
                title: Text(circle['name'].toString()),
                onTap: () => Navigator.pop(c, circle),
              ),
          ],
        ),
      ),
    );
    if (target == null || !context.mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Share with ${target['name']}?'),
        content: Text(text, maxLines: 8, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Share'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final details = Map<String, dynamic>.from(
      await store.api.request('GET', '/crew?circle=${target['id']}') as Map,
    );
    final modern = details['chatFeatures'] == true;
    if (!modern && (image.isNotEmpty || text.length > 1950)) {
      throw const ApiFailure(
        'Update the server to share photos or long replies.',
      );
    }
    // Forwarding is literal: it must never execute an @mention embedded in quoted AI output.
    await store.api.request('POST', '/crew/messages?circle=${target['id']}', {
      'id': newId(),
      'text': 'Shared reply\n$text',
      if (modern) 'image': image,
      if (modern) 'forwarded': true,
    });
    if (context.mounted) message(context, 'Shared with ${target['name']}.');
  });
}
