import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'design.dart';
import 'model.dart';
import 'store.dart';
import 'conversation_design.dart';
import 'chat_actions.dart';
import 'photo_picker.dart';
import 'voice.dart';

class CrewChat extends StatefulWidget {
  final AppStore store;
  final String? circleId;
  const CrewChat({super.key, required this.store, this.circleId});
  @override
  State<CrewChat> createState() => _CrewChatState();
}

class _CrewChatState extends State<CrewChat> with WidgetsBindingObserver {
  final text = TextEditingController(), scroll = ScrollController();
  final voice = VoiceSession();
  List<Map<String, dynamic>> messages = [];
  Map<String, dynamic> detail = {};
  Map<String, dynamic>? outgoing;
  Timer? poll;
  bool loading = true,
      fetching = false,
      sending = false,
      active = true,
      recording = false,
      disposing = false;
  String? error;
  String attachment = '', id = newId();
  int revision = 0;
  String get circle => widget.circleId ?? widget.store.crew['id'].toString();
  String get path => '/crew/messages?circle=$circle';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
    loadDetails();
    poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (active && !sending) load();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
    if (!active) {
      stopMic();
    } else {
      load();
    }
  }

  @override
  void dispose() {
    disposing = true;
    poll?.cancel();
    voice.stop();
    WidgetsBinding.instance.removeObserver(this);
    text.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> loadDetails() async {
    try {
      final result = await widget.store.api.request(
        'GET',
        '/crew?circle=$circle',
      );
      if (mounted) {
        setState(() => detail = Map<String, dynamic>.from(result as Map));
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  void follow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> load() async {
    if (fetching || sending) return;
    fetching = true;
    final version = revision;
    final nearBottom = !scroll.hasClients || scroll.position.extentAfter < 80;
    try {
      final result = await widget.store.api.request('GET', path);
      if (!mounted || version != revision) return;
      final next = (result as List)
          .map((x) => Map<String, dynamic>.from(x as Map))
          .toList();
      final changed = jsonEncode(next) != jsonEncode(messages);
      if (changed || loading || error != null) {
        setState(() {
          messages = next;
          loading = false;
          error = null;
        });
      }
      if (changed && nearBottom) follow();
    } catch (e) {
      if (mounted && version == revision) {
        setState(() {
          loading = false;
          error = e.toString();
        });
      }
    } finally {
      fetching = false;
    }
  }

  Future<void> send() async {
    if (sending || recording) return;
    final content = outgoing?['body']?.toString() ?? text.text.trim();
    final photo = outgoing?['image']?.toString() ?? attachment;
    if (content.isEmpty && photo.isEmpty) return;
    final payload = content.isEmpty ? 'Photo attachment' : content;
    final mentions = RegExp(
      r'(?<![\w])@(Milo|Sage)\b',
      caseSensitive: false,
    ).hasMatch(payload);
    var allowed = false;
    if (mentions) {
      if (!mounted) return;
      allowed =
          await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: const Text('Ask an AI companion?'),
              content: const Text(
                'This tagged message and your earlier tagged exchanges with this companion in this circle are sent to the AI provider. The reply is visible to everyone in this circle. Other circle messages and private companion history stay separate. Attached photos are not interpreted.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Ask AI'),
                ),
              ],
            ),
          ) ??
          false;
      if (!allowed || !mounted) return;
    }
    revision++;
    setState(() {
      sending = true;
      error = null;
      outgoing = {'id': id, 'body': payload, 'image': photo};
    });
    follow();
    try {
      final result = await widget.store.api.request('POST', path, {
        'id': id,
        'text': payload,
        if (detail['chatFeatures'] == true) 'image': photo,
        if (detail['chatFeatures'] == true) 'aiAllowed': allowed,
      });
      if (!mounted) return;
      setState(() {
        messages = (result as List)
            .map((x) => Map<String, dynamic>.from(x as Map))
            .toList();
        outgoing = null;
        text.clear();
        attachment = '';
        id = newId();
      });
      follow();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> attach() async {
    await attempt(context, () async {
      final photo = await attachChatPhoto(context, widget.store);
      if (photo != null && mounted) setState(() => attachment = photo);
    });
  }

  void stopMic() {
    voice.stop();
    if (mounted) setState(() => recording = false);
  }

  Future<void> dictate() async {
    if (recording) {
      stopMic();
      return;
    }
    if (sending) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final before = text.text;
    final words = <int, String>{};
    setState(() => recording = true);
    try {
      await voice.prepare();
      final config = Map<String, dynamic>.from(
        await widget.store.api.request(
              'POST',
              '/crew/messages/dictation?circle=$circle',
            )
            as Map,
      );
      if (!mounted || !recording) return;
      await voice.start(config, (event) {
        if (!mounted) return;
        if (event['type'] == 'dictation') {
          words[(event['order'] as num).toInt()] = event['text'].toString();
          final combined = ([
            before,
            ...words.values,
          ].where((x) => x.isNotEmpty).join(' '));
          text.text = combined.length > 2000
              ? combined.substring(0, 2000)
              : combined;
          text.selection = TextSelection.collapsed(offset: text.text.length);
        }
        if (event['type'] == 'ended') setState(() => recording = false);
        if (event['type'] == 'error') {
          setState(() => error = event['text'].toString());
        }
      });
    } catch (e) {
      stopMic();
      if (mounted) setState(() => error = e.toString());
    }
  }

  Future<void> options(String option) async {
    if (option == 'invite') {
      await loadDetails();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Invite a friend'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SelectableText(detail['invite_code']?.toString() ?? ''),
              const SizedBox(height: 12),
              const Text(
                'Single-use code. Return here for a fresh code after a friend joins.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: detail['invite_code'].toString()),
                );
                if (c.mounted) Navigator.pop(c);
              },
              child: const Text('Copy code'),
            ),
          ],
        ),
      );
      return;
    }
    if (option == 'sharing') {
      await widget.store.api.request(
        'PUT',
        '/crew/messages/sharing?circle=$circle',
        {'enabled': detail['sharing'] != true},
      );
      await loadDetails();
      await load();
      return;
    }
    final delete = option == 'delete';
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(delete ? 'Delete this circle?' : 'Leave this circle?'),
        content: Text(
          delete
              ? 'This deletes the circle and its shared messages for everyone. Personal workouts and private conversations stay saved.'
              : 'You will lose access to this circle. Your other circles and personal progress stay saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(delete ? 'Delete' : 'Leave'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await (delete
        ? widget.store.deleteCrew(circle: circle)
        : widget.store.leave(circle: circle));
    if (mounted) Navigator.pop(context);
  }

  Future<void> removeMessage(String messageId) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this message?'),
        content: const Text(
          'This also removes its attached photo and AI reply for everyone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await attempt(context, () async {
      await widget.store.api.request(
        'DELETE',
        '/crew/messages/$messageId?circle=$circle',
      );
      await load();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        detail['name']?.toString() ?? 'Circle',
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Circle options',
          onSelected: (value) => attempt(context, () => options(value)),
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'invite',
              child: Text('View & copy invite'),
            ),
            if (detail['chatFeatures'] == true)
              PopupMenuItem(
                value: 'sharing',
                child: Text(
                  detail['sharing'] == true
                      ? 'Pause my activity updates'
                      : 'Share my activity updates',
                ),
              ),
            const PopupMenuItem(value: 'leave', child: Text('Leave circle')),
            if (detail['canDelete'] == true)
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete circle for everyone'),
              ),
          ],
        ),
      ],
    ),
    body: ConversationBackdrop(
      motif: 'crew',
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: loading
                  ? const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : ListView(
                      controller: scroll,
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (messages.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: body(
                              'Say hello, share a small win, or ask @Milo or @Sage for a little support.',
                            ),
                          ),
                        for (final m in messages) ...[
                          MessageBubble(
                            key: ValueKey(m['id']),
                            name: m['activity'] == true
                                ? '${m['name']} · movement update'
                                : m['mine'] == true
                                ? 'You'
                                : m['name'].toString(),
                            text: m['body'].toString(),
                            image: m['image']?.toString() ?? '',
                            mine: m['mine'] == true,
                            timestamp: m['created_at']?.toString(),
                            onDelete:
                                m['mine'] == true &&
                                    m['activity'] != true &&
                                    !sending
                                ? () => removeMessage(m['id'].toString())
                                : null,
                            onShare: m['activity'] != true
                                ? () => forwardToCircle(
                                    context,
                                    widget.store,
                                    m['body'].toString(),
                                    image: m['image']?.toString() ?? '',
                                  )
                                : null,
                          ),
                          if ((m['ai_reply']?.toString() ?? '').isNotEmpty)
                            MessageBubble(
                              name: m['ai_persona'] == 'move'
                                  ? 'Milo (AI)'
                                  : 'Sage (AI)',
                              text: m['ai_reply'].toString(),
                              mine: false,
                              onShare: () => forwardToCircle(
                                context,
                                widget.store,
                                m['ai_reply'].toString(),
                              ),
                            ),
                        ],
                        if (outgoing != null)
                          MessageBubble(
                            name: 'You',
                            text: outgoing!['body'].toString(),
                            image: outgoing!['image'].toString(),
                            mine: true,
                            status: sending
                                ? 'Sending…'
                                : 'Not sent · retry below',
                          ),
                      ],
                    ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(child: errorNotice(error!)),
                    TextButton(
                      onPressed: sending
                          ? null
                          : () => outgoing != null ? send() : load(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            if (attachment.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    chatPhoto(attachment, size: 64),
                    IconButton(
                      tooltip: 'Remove attachment',
                      onPressed: sending
                          ? null
                          : () => setState(() => attachment = ''),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            if (recording)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Listening · tap the microphone to stop',
                  style: TextStyle(color: accent(context), fontSize: 12),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Attach a photo',
                    onPressed:
                        !sending &&
                            !recording &&
                            outgoing == null &&
                            PhotoPicker().supported &&
                            detail['chatFeatures'] == true
                        ? attach
                        : null,
                    icon: const Icon(Icons.attach_file_rounded),
                  ),
                  Expanded(
                    child: TextField(
                      controller: text,
                      maxLength: 2000,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: detail['chatFeatures'] == true
                            ? 'Message · @Milo or @Sage'
                            : 'Message',
                        counterText: '',
                      ),
                      enabled: !sending && !recording && outgoing == null,
                    ),
                  ),
                  IconButton(
                    tooltip: recording ? 'Stop dictation' : 'Dictate a message',
                    onPressed:
                        !sending &&
                            outgoing == null &&
                            voice.supported &&
                            detail['chatFeatures'] == true
                        ? dictate
                        : null,
                    icon: Icon(
                      recording
                          ? Icons.stop_circle_outlined
                          : Icons.mic_none_rounded,
                      color: recording ? accent(context) : null,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Send message',
                    onPressed: sending || recording ? null : send,
                    icon: Icon(
                      Icons.arrow_upward_rounded,
                      color: accent(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
