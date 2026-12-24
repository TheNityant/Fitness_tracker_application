import 'package:flutter/material.dart';
import 'design.dart';
import 'store.dart';
import 'model.dart';

class CompanionEntry extends StatelessWidget {
  final AppStore store;
  const CompanionEntry({super.key, required this.store});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_outlined, color: lime),
              const SizedBox(width: 10),
              Expanded(child: title('A little support', size: 22)),
              pill('AI'),
            ],
          ),
          const SizedBox(height: 8),
          body(
            'Talk about movement, sleep, food or rest. A clearly labelled AI companion, in your private space.',
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => CompanionScreen(store: store),
              ),
            ),
            child: const Text('Meet your AI companion'),
          ),
        ],
      ),
    ),
  );
}

class CompanionScreen extends StatefulWidget {
  final AppStore store;
  const CompanionScreen({super.key, required this.store});
  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends State<CompanionScreen> {
  final text = TextEditingController();
  Map<String, dynamic> data = {};
  bool busy = false;
  String? error;
  String messageId = newId();
  @override
  void initState() {
    super.initState();
    if (widget.store.online) load('GET');
  }

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  Future<void> load(String method, [Map<String, dynamic>? body]) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.store.api.request(method, '/companion', body);
      if (mounted) {
        setState(() {
          data = Map<String, dynamic>.from(result as Map);
          if (method == 'POST') {
            text.clear();
            messageId = newId();
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Your AI companion'),
      backgroundColor: ink,
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (MediaQuery.viewInsetsOf(context).bottom == 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        body(
                          'AI can make mistakes. General wellbeing ideas, not medical advice. Only this conversation is shared with the configured AI provider; reflections and crew data stay excluded.',
                        ),
                        if (!widget.store.online)
                          body(
                            'Connect the app to use private saved conversations. No AI replies are simulated.',
                          ),
                        if (widget.store.online)
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Allow AI conversation'),
                            subtitle: const Text(
                              'Saved to this guest profile. Turn off to stop sharing new messages.',
                            ),
                            value: data['enabled'] == true,
                            onChanged: busy
                                ? null
                                : (v) => load('PUT', {'enabled': v}),
                          ),
                        if (widget.store.online && data['available'] == false)
                          body('The AI provider is not configured yet.'),
                        if (error != null)
                          Text(
                            error!,
                            style: const TextStyle(color: Color(0xFFFFC59A)),
                          ),
                        if (busy) const LinearProgressIndicator(),
                      ],
                    ),
                  ),

                if ((data['turns'] as List? ?? []).isEmpty)
                  body(
                    'What would help today: an easier start, a rest day, or a steadier sleep routine?',
                  ),
                for (final turn in data['turns'] as List? ?? []) ...[
                  Text('You', style: const TextStyle(color: muted)),
                  SelectableText(turn['question'].toString()),
                  const SizedBox(height: 12),
                  eyebrow('AI COMPANION'),
                  const SizedBox(height: 6),
                  SelectableText(turn['answer'].toString()),
                  const SizedBox(height: 24),
                ],
              ],
            ),
          ),
          if (widget.store.online)
            Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: text,
                          enabled:
                              !busy &&
                              data['enabled'] == true &&
                              data['available'] == true,
                          maxLength: 2000,
                          minLines: 1,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: 'What’s on your mind?',
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Send to AI companion',
                        onPressed:
                            busy ||
                                data['enabled'] != true ||
                                data['available'] != true
                            ? null
                            : () {
                                if (text.text.trim().isNotEmpty) {
                                  load('POST', {
                                    'id': messageId,
                                    'text': text.text.trim(),
                                  });
                                }
                              },
                        icon: const Icon(Icons.send_rounded, color: lime),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () async {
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
                            if (yes == true) load('DELETE');
                          },
                    child: const Text('Clear conversation & turn off AI'),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
