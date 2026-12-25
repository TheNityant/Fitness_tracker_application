import 'package:flutter/material.dart';
import 'design.dart';
import 'model.dart';
import 'store.dart';

const supportedZones = [
  'Asia/Kolkata',
  'UTC',
  'Europe/London',
  'America/New_York',
  'America/Los_Angeles',
  'Asia/Singapore',
  'Australia/Sydney',
];

/// Own controllers for the entire sheet lifecycle, including its closing animation.
class ProfileEditor extends StatefulWidget {
  final AppStore store;
  const ProfileEditor({super.key, required this.store});
  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditor> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name;
  late String kind, zone;
  late int minutes, goal;
  bool saving = false;
  String? error;
  @override
  void initState() {
    super.initState();
    final p = widget.store.profile!;
    name = TextEditingController(text: p.name);
    kind = p.kind;
    zone = p.zone;
    minutes = p.minutes;
    goal = p.goal;
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SheetPage(
    label: 'Edit preferences',
    child: SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          24,
          24,
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              eyebrow('MAKE ROOM FOR REAL LIFE'),
              SizedBox(height: 12),
              title('Your rhythm can change.', size: 29),
              SizedBox(height: 12),
              body(
                'Adjust the plan, keep the progress. Your history and earned milestones stay with you.',
              ),
              SizedBox(height: 22),
              TextFormField(
                controller: name,
                maxLength: 40,
                decoration: InputDecoration(
                  labelText: 'Your name',
                  counterText: '',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Add a name.'
                    : null,
              ),
              SizedBox(height: 20),
              eyebrow('YOUR GO-TO MOVE'),
              SizedBox(height: 8),
              Wrap(
                runSpacing: 12,
                spacing: 8,
                children:
                    kinds
                        .map<Widget>(
                          (k) => SelectionChip(
                            label: k,
                            selected: kind == k,
                            onSelected: saving
                                ? null
                                : (_) => setState(() => kind = k),
                          ),
                        )
                        .toList()
                      ..add(
                        CustomRhythm(
                          kind: kind,
                          minutes: minutes,
                          movement: true,
                          onChanged: (k, n) => setState(() {
                            kind = k;
                          }),
                        ),
                      ),
              ),
              SizedBox(height: 18),
              eyebrow('TIME FOR YOURSELF'),
              SizedBox(height: 8),
              Wrap(
                runSpacing: 12,
                spacing: 8,
                children:
                    {5, 10, 20}
                        .toList()
                        .map<Widget>(
                          (n) => SelectionChip(
                            label: '$n min',
                            selected: minutes == n,
                            onSelected: saving
                                ? null
                                : (_) => setState(() => minutes = n),
                          ),
                        )
                        .toList()
                      ..add(
                        CustomRhythm(
                          kind: kind,
                          minutes: minutes,
                          movement: false,
                          onChanged: (k, n) => setState(() {
                            minutes = n;
                          }),
                        ),
                      ),
              ),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: body('Movement days per week')),
                  IconButton(
                    tooltip: 'Fewer movement days',
                    onPressed: saving || goal <= 1
                        ? null
                        : () => setState(() => goal--),
                    icon: Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '$goal',
                    key: ValueKey('profile-goal'),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    tooltip: 'More movement days',
                    onPressed: saving || goal >= 7
                        ? null
                        : () => setState(() => goal++),
                    icon: Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              body(
                'Rest days belong in your week. Changing this goal updates the shared crew target too.',
              ),
              SizedBox(height: 18),
              DropdownButtonFormField<String>(
                initialValue: zone,
                isExpanded: true,
                decoration: InputDecoration(labelText: 'Time zone'),
                items: {...supportedZones, zone}
                    .map((z) => DropdownMenuItem(value: z, child: Text(z)))
                    .toList(),
                onChanged: saving ? null : (z) => setState(() => zone = z!),
              ),
              SizedBox(height: 12),
              body(
                'Changing your time zone affects new logs. Existing dates keep their recorded calendar day.',
              ),
              if (error != null)
                Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    error!,
                    style: TextStyle(color: Color(0xFFFFC59A)),
                  ),
                ),
              SizedBox(height: 20),
              Primary(
                saving ? 'Saving your rhythm…' : 'Save my preferences',
                onTap: saving
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        setState(() {
                          saving = true;
                          error = null;
                        });
                        try {
                          await widget.store.updateProfile(
                            Profile(
                              name: name.text.trim(),
                              kind: kind,
                              goal: goal,
                              minutes: minutes,
                              zone: zone,
                              photo: widget.store.profile!.photo,
                            ),
                          );
                          if (context.mounted) Navigator.pop(context);
                        } catch (e) {
                          if (mounted) setState(() => error = e.toString());
                        } finally {
                          if (mounted) setState(() => saving = false);
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
