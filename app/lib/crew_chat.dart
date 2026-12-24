import 'dart:async';
import 'package:flutter/material.dart';
import 'design.dart';
import 'model.dart';
import 'store.dart';

class CrewChat extends StatefulWidget {
  final AppStore store;
  const CrewChat({super.key, required this.store});
  @override
  State<CrewChat> createState() => _CrewChatState();
}

class _CrewChatState extends State<CrewChat> with WidgetsBindingObserver {
  final text = TextEditingController(), scroll = ScrollController();
  List<Map<String, dynamic>> messages = [];
  Timer? poll;
  bool busy = false, active = true, sending = false;
  String? error;
  String id = newId();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
    poll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (active && !busy) load();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    active = state == AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    text.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> load({bool send = false}) async {
    if (busy) return;
    final follow = !scroll.hasClients || scroll.position.extentAfter < 80;
    setState(() {
      busy = true;
      if (send) sending = true;
    });
    try {
      final result = await widget.store.api.request(
        send ? 'POST' : 'GET',
        '/crew/messages',
        send ? {'id': id, 'text': text.text.trim()} : null,
      );
      if (!mounted) return;
      setState(() {
        messages = (result as List)
            .map((x) => Map<String, dynamic>.from(x as Map))
            .toList();
        error = null;
        if (send) {
          text.clear();
          id = newId();
        }
      });
      if (follow || send) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && scroll.hasClients) {
            scroll.jumpTo(scroll.position.maxScrollExtent);
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Crew conversation')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              controller: scroll,
              padding: const EdgeInsets.all(20),
              children: [
                body(
                  'Shared with current crew members. Updates every 5 seconds. Only send what you want the crew to see.',
                ),
                const SizedBox(height: 20),
                if (messages.isEmpty)
                  body('A little encouragement can be the first message.'),
                for (final m in messages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                m['name'].toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (m['mine'] == true)
                              IconButton(
                                tooltip: 'Delete my message',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                ),
                                onPressed: busy
                                    ? null
                                    : () => attempt(context, () async {
                                        await widget.store.api.request(
                                          'DELETE',
                                          '/crew/messages/${m['id']}',
                                        );
                                        await load();
                                      }),
                              ),
                          ],
                        ),
                        SelectableText(m['body'].toString()),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(child: errorNotice(error!)),
                  TextButton(
                    onPressed: busy ? null : load,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          if (sending || (busy && messages.isEmpty))
            const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: text,
                    maxLength: 2000,
                    minLines: 1,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Message your crew',
                    ),
                    enabled: !sending,
                  ),
                ),
                IconButton(
                  tooltip: 'Send crew message',
                  onPressed: busy
                      ? null
                      : () {
                          if (text.text.trim().isNotEmpty) load(send: true);
                        },
                  icon: Icon(Icons.send_rounded, color: accent(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
