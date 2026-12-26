import 'dart:convert';
import 'package:flutter/material.dart';
import 'design.dart';
import 'store.dart';
import 'model.dart';
import 'voice.dart';
import 'crew_chat.dart';
import 'conversation_design.dart';
import 'chat_actions.dart';
import 'photo_picker.dart';

const companionNames = {'move': 'Milo', 'rest': 'Sage'};

class CompanionEntry extends StatelessWidget {
  final AppStore store;
  const CompanionEntry({super.key, required this.store});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title('Your conversations', size: 23),
          const SizedBox(height: 8),
          body('Your circles and private AI companions.'),
          const SizedBox(height: 12),
          for (final circle in store.circles)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: accent(context).withValues(alpha: .1),
                child: Icon(Icons.people_alt_outlined, color: accent(context)),
              ),
              title: Text(
                circle['name'].toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: const Text('Circle · friends & shared moves'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      CrewChat(store: store, circleId: circle['id'].toString()),
                ),
              ),
            ),
          for (final persona in companionNames.keys)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: accent(context).withValues(alpha: .1),
                child: Text(
                  companionNames[persona]![0],
                  style: TextStyle(color: accent(context)),
                ),
              ),
              title: Text('${companionNames[persona]} (AI)'),
              subtitle: Text(
                persona == 'move'
                    ? 'Movement and motivation'
                    : 'Rest, sleep and everyday food',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      CompanionScreen(store: store, persona: persona),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class CompanionScreen extends StatefulWidget {
  final AppStore store;
  final String persona;
  final VoiceSession? voice;
  const CompanionScreen({
    super.key,
    required this.store,
    this.persona = 'move',
    this.voice,
  });
  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends State<CompanionScreen> {
  final text = TextEditingController(), scroll = ScrollController();
  late final VoiceSession voice = widget.voice ?? VoiceSession();
  int voiceAttempt = 0;
  Map<String, dynamic> data = {};
  List<Map<String, dynamic>> pending = [];
  bool busy = false, voiceActive = false, savingVoice = false, away = false;
  bool disposing = false;
  late final String storageKey;
  String? error;
  String messageId = newId(), voiceStatus = '', attachment = '';
  Map<String, dynamic>? outgoing;
  String get path => '/companion?persona=${widget.persona}';
  String get pendingKey => storageKey;
  @override
  void initState() {
    super.initState();
    storageKey = '${widget.store.prefix}voice_${widget.persona}';
    try {
      final raw = widget.store.prefs.getString(pendingKey);
      if (raw != null) {
        pending = (jsonDecode(raw) as List)
            .map((x) => Map<String, dynamic>.from(x as Map))
            .toList();
      }
    } catch (_) {
      error =
          'Could not read unsaved voice turns. Clear the conversation to reset them.';
    }
    scroll.addListener(() {
      final value = scroll.hasClients && scroll.position.extentAfter > 100;
      if (value != away && mounted) setState(() => away = value);
    });
    if (widget.store.online) load('GET');
  }

  @override
  void dispose() {
    disposing = true;
    stopVoice();
    text.dispose();
    scroll.dispose();
    super.dispose();
  }

  void follow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scroll.hasClients) {
        scroll.jumpTo(scroll.position.maxScrollExtent);
      }
    });
  }

  Future<void> load(String method, [Map<String, dynamic>? body]) async {
    final nearBottom = !scroll.hasClients || scroll.position.extentAfter < 100;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (method == 'POST') {
        outgoing ??= {
          ...?body,
          if (data['chatImages'] == true) 'image': attachment,
        };
      }
      final result = await widget.store.api.request(
        method,
        path,
        method == 'POST' ? outgoing : body,
      );
      if (!mounted) return;
      setState(() {
        data = Map<String, dynamic>.from(result as Map);
        if (method == 'POST') {
          text.clear();
          attachment = '';
          outgoing = null;
          messageId = newId();
        }
      });
      if (nearBottom || method == 'POST') follow();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> persistPending() async {
    final saved = await widget.store.prefs.setString(
      pendingKey,
      jsonEncode(pending),
    );
    if (!saved) {
      throw StateError('Local storage did not save the voice transcript.');
    }
  }

  Future<void> drain() async {
    if (savingVoice || pending.isEmpty || data['enabled'] != true) return;
    setState(() => savingVoice = true);
    try {
      while (pending.isNotEmpty) {
        final result = await widget.store.api.request(
          'POST',
          '/companion/voice-turn?persona=${widget.persona}',
          pending.first,
        );
        pending.removeAt(0);
        await persistPending();
        if (!mounted) return;
        setState(() => data = Map<String, dynamic>.from(result as Map));
        follow();
      }
    } catch (e) {
      stopVoice();
      if (mounted) {
        setState(
          () => error =
              'Voice stopped because a transcript could not be saved. Retry saving before starting another call.',
        );
      }
    } finally {
      if (mounted) setState(() => savingVoice = false);
    }
  }

  void voiceEvent(Map<String, dynamic> event) async {
    if (!mounted || disposing) return;
    switch (event['type']) {
      case 'turn':
        pending.add({
          'id': newId(),
          'question': event['question'],
          'answer': event['answer'],
        });
        try {
          await persistPending();
          await drain();
        } catch (_) {
          stopVoice();
          if (mounted) {
            setState(
              () => error =
                  'Voice transcript could not be stored on this device.',
            );
          }
        }
      case 'stored':
        setState(() => data = Map<String, dynamic>.from(event['data'] as Map));
        follow();
      case 'status':
        setState(() => voiceStatus = event['text'].toString());
      case 'error':
        setState(() => error = event['text'].toString());
      case 'ended':
        voiceAttempt++;
        setState(() => voiceActive = false);
    }
  }

  void stopVoice() {
    voiceAttempt++;
    if (mounted && !disposing) {
      setState(() => voiceActive = false);
    } else {
      voiceActive = false;
    }
    voice.stop();
  }

  Future<void> startVoice({bool read = false}) async {
    if (busy || voiceActive || savingVoice) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final attempt = ++voiceAttempt;
    if (pending.isNotEmpty) {
      setState(
        () => error =
            'Save or clear the pending voice turns before starting another call.',
      );
      return;
    }
    if (!read) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Start a voice conversation?'),
          content: const Text(
            'Microphone audio is sent to the configured speech provider. Conversation text is shared with the reply provider and saved to this guest profile. Reflections, photos and crew messages stay excluded. Calls end after five minutes. Interrupted replies may remain in the text history.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Allow microphone'),
            ),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    try {
      if (!mounted || attempt != voiceAttempt) return;
      setState(() {
        voiceActive = true;
        voiceStatus = read ? 'Preparing reading' : 'Connecting';
        error = null;
      });
      // Resume playback from this explicit user action before waiting for network.
      await voice.prepare();
      if (!mounted || attempt != voiceAttempt) return;
      final result = await widget.store.api.request(
        'POST',
        '/companion/live-session?persona=${widget.persona}',
      );
      if (!mounted || attempt != voiceAttempt || !voiceActive) return;
      final config = Map<String, dynamic>.from(result as Map);
      if (config['transport'] == 'assemblyai') {
        config['replyUrl'] = '${widget.store.api.base}$path';
        config['guestToken'] = widget.store.api.token;
      }
      if (read) {
        final turns = data['turns'] as List? ?? [];
        if (turns.isEmpty) {
          stopVoice();
          return;
        }
        config['readText'] = (turns.last as Map)['answer'];
      }
      await voice.start(config, (event) {
        if (attempt == voiceAttempt) voiceEvent(event);
      });
    } catch (_) {
      if (attempt != voiceAttempt) return;
      stopVoice();
      if (mounted) {
        setState(
          () => error =
              'Voice could not start. Check microphone permission, connection and configured speech access.',
        );
      }
    }
  }

  Future<void> clear() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Clear this conversation?'),
        content: const Text(
          'Saved messages are deleted and AI consent is turned off. Provider retention follows the provider’s policy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    stopVoice();
    await load('DELETE');
    if (error == null) {
      pending.clear();
      outgoing = null;
      attachment = '';
      text.clear();
      messageId = newId();
      await widget.store.prefs.remove(pendingKey);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('${companionNames[widget.persona]} (AI)'),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Conversation options',
          enabled: !busy && !savingVoice && !voiceActive,
          onSelected: (value) {
            if (value == 'clear') clear();
            if (value == 'off') {
              stopVoice();
              load('PUT', {'enabled': false});
            }
            if (value == 'read') startVoice(read: true);
            if (value == 'privacy') {
              showDialog<void>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Privacy & AI limitations'),
                  content: Text(
                    'Only this private conversation is shared with the configured AI providers. Photos are saved but never sent for image interpretation. Circle messages, reflections and profile photos are excluded. AI can make mistakes and does not provide medical advice.\n\nText: ${data['provider'] ?? 'Not configured'}\nVoice: ${data['voiceProvider'] ?? 'Not configured'}',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text('Done'),
                    ),
                  ],
                ),
              );
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'privacy',
              child: Text('Privacy & AI limitations'),
            ),
            if (data['enabled'] == true)
              const PopupMenuItem(value: 'off', child: Text('Turn off AI')),
            if (data['enabled'] == true &&
                data['voiceAvailable'] == true &&
                (data['turns'] as List? ?? []).isNotEmpty)
              const PopupMenuItem(
                value: 'read',
                child: Text('Read last reply'),
              ),
            const PopupMenuItem(
              value: 'clear',
              child: Text('Clear conversation & turn off AI'),
            ),
          ],
        ),
      ],
      backgroundColor: ink,
    ),
    body: ConversationBackdrop(
      motif: widget.persona,
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    'AI companion · General wellbeing support',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                  if (!widget.store.online)
                    body(
                      'Connect the app to use private saved conversations. No AI replies are simulated.',
                    ),
                  if (widget.store.online && data['enabled'] != true)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Allow AI conversation'),
                      subtitle: const Text(
                        'Saved to this guest profile. Turn off to stop sharing new messages.',
                      ),
                      value: data['enabled'] == true,
                      onChanged: busy || voiceActive
                          ? null
                          : (v) => load('PUT', {'enabled': v}),
                    ),
                  if (widget.store.online && data['available'] == false)
                    body('Text replies are not configured yet.'),
                  const SizedBox(height: 20),
                  if ((data['turns'] as List? ?? []).isEmpty)
                    body(
                      widget.persona == 'move'
                          ? 'What would make moving easier today?'
                          : 'Would rest, sleep or an everyday food routine help today?',
                    ),
                  for (final turn in data['turns'] as List? ?? []) ...[
                    MessageBubble(
                      name: 'You',
                      text: turn['question'].toString(),
                      image: turn['image']?.toString() ?? '',
                      mine: true,
                    ),
                    MessageBubble(
                      name: '${companionNames[widget.persona]} (AI)',
                      text: turn['answer'].toString(),
                      mine: false,
                      onShare: () => forwardToCircle(
                        context,
                        widget.store,
                        '${companionNames[widget.persona]} (AI)\n${turn['answer']}',
                      ),
                    ),
                  ],
                  if (outgoing != null) ...[
                    MessageBubble(
                      name: 'You',
                      text: outgoing!['text'].toString(),
                      image: outgoing!['image']?.toString() ?? '',
                      mine: true,
                      status: busy ? 'Sending…' : 'Not sent · retry below',
                    ),
                    if (busy)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: body(
                          '${companionNames[widget.persona]} is thinking…',
                        ),
                      ),
                  ],
                  for (final turn in pending) ...[
                    MessageBubble(
                      name: 'You',
                      text: turn['question'].toString(),
                      mine: true,
                      status: 'Voice turn waiting to save',
                    ),
                    MessageBubble(
                      name: '${companionNames[widget.persona]} (AI)',
                      text: turn['answer'].toString(),
                      mine: false,
                      status: 'Voice turn waiting to save',
                    ),
                  ],
                ],
              ),
            ),
            if (away)
              TextButton.icon(
                onPressed: follow,
                icon: const Icon(Icons.arrow_downward, size: 16),
                label: const Text('Latest reply'),
              ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(child: errorNotice(error!)),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => outgoing != null
                                ? load('POST', outgoing)
                                : pending.isNotEmpty
                                ? drain()
                                : load('GET'),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            if (pending.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  '${pending.length} voice turns waiting to save',
                  style: const TextStyle(color: muted),
                ),
              ),
            if (savingVoice)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Saving voice conversation…',
                  style: TextStyle(color: muted, fontSize: 12),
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
                      onPressed: busy
                          ? null
                          : () => setState(() => attachment = ''),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            if (voiceActive)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(child: Text(voiceStatus)),
                    FilledButton.tonalIcon(
                      onPressed: stopVoice,
                      icon: const Icon(Icons.stop_rounded),
                      label: const Text('End voice'),
                    ),
                  ],
                ),
              ),
            if (widget.store.online)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if ((data['turns'] as List? ?? []).isEmpty &&
                        data['enabled'] == true &&
                        data['available'] == true &&
                        !voiceActive)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final suggestion
                                in widget.persona == 'move'
                                    ? [
                                        'I have five minutes',
                                        'Help me start again',
                                      ]
                                    : [
                                        'Help me wind down',
                                        'A balanced meal idea',
                                      ])
                              ActionChip(
                                label: Text(suggestion),
                                onPressed: busy
                                    ? null
                                    : () {
                                        text.text = suggestion;
                                        text.selection =
                                            TextSelection.collapsed(
                                              offset: text.text.length,
                                            );
                                      },
                              ),
                          ],
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        IconButton(
                          tooltip: 'Attach a photo',
                          onPressed:
                              !busy &&
                                  !voiceActive &&
                                  outgoing == null &&
                                  data['enabled'] == true &&
                                  PhotoPicker().supported &&
                                  data['chatImages'] == true
                              ? () => attempt(context, () async {
                                  final photo = await attachChatPhoto(
                                    context,
                                    widget.store,
                                    ai: true,
                                  );
                                  if (photo != null && mounted) {
                                    setState(() => attachment = photo);
                                  }
                                })
                              : null,
                          icon: const Icon(Icons.attach_file_rounded),
                        ),
                        Expanded(
                          child: TextField(
                            controller: text,
                            enabled:
                                !busy &&
                                !voiceActive &&
                                outgoing == null &&
                                data['enabled'] == true &&
                                data['available'] == true,
                            maxLength: 2000,
                            minLines: 1,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              hintText: 'Message',
                              counterText: '',
                            ),
                          ),
                        ),
                        if (data['enabled'] == true &&
                            data['voiceAvailable'] == true &&
                            voice.supported)
                          IconButton(
                            tooltip: voiceActive
                                ? 'End voice'
                                : 'Start voice conversation',
                            onPressed: busy || savingVoice
                                ? null
                                : voiceActive
                                ? stopVoice
                                : () => startVoice(),
                            icon: Icon(
                              voiceActive
                                  ? Icons.stop_circle_outlined
                                  : Icons.mic_none_rounded,
                              color: voiceActive ? accent(context) : null,
                            ),
                          ),
                        IconButton(
                          tooltip: 'Send to AI companion',
                          onPressed:
                              busy ||
                                  savingVoice ||
                                  voiceActive ||
                                  data['enabled'] != true ||
                                  data['available'] != true
                              ? null
                              : () {
                                  if (text.text.trim().isNotEmpty ||
                                      attachment.isNotEmpty ||
                                      outgoing != null) {
                                    load('POST', {
                                      'id': messageId,
                                      'text': text.text.trim().isEmpty
                                          ? 'Photo attachment'
                                          : text.text.trim(),
                                    });
                                  }
                                },
                          icon: Icon(
                            Icons.send_rounded,
                            color: accent(context),
                          ),
                        ),
                      ],
                    ),
                    if (MediaQuery.viewInsetsOf(context).bottom == 0)
                      TextButton(
                        onPressed: busy || savingVoice ? null : clear,
                        child: const Text('Clear conversation & turn off AI'),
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
