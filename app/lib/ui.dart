import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'model.dart';
import 'store.dart';
import 'design.dart';
import 'profile_editor.dart';
import 'journey_cards.dart';
import 'ambient.dart';
import 'companion.dart';
import 'profile_photo.dart';

class RepTogetherApp extends StatelessWidget {
  final AppStore store;
  final bool useFonts;
  const RepTogetherApp({super.key, required this.store, this.useFonts = true});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final chosenAccent = themeAccents[store.themeKey] ?? lime;
      return MaterialApp(
        title: 'RepTogether · Every rep moves you forward',
        debugShowCheckedModeBanner: false,
        initialRoute: '/',
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: ink,
          colorScheme: ColorScheme.dark(
            primary: chosenAccent,
            secondary: chosenAccent,
            onSecondary: ink,
            secondaryContainer: Color(0xFF293B15),
            onSecondaryContainer: white,
            surface: card,
            onPrimary: ink,
            onSurface: white,
          ),
          fontFamily: useFonts ? 'Manrope' : null,
          textTheme: ThemeData.dark().textTheme.apply(
            fontFamily: useFonts ? 'Manrope' : null,
            bodyColor: white,
            displayColor: white,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Color(0xFF18221A),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
          snackBarTheme: SnackBarThemeData(
            backgroundColor: Color(0xFF26362A),
            contentTextStyle: TextStyle(color: white),
          ),
          dialogTheme: DialogThemeData(
            backgroundColor: card,
            constraints: BoxConstraints(maxWidth: 400),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          bottomSheetTheme: BottomSheetThemeData(
            constraints: BoxConstraints(maxWidth: 440),
          ),
          useMaterial3: true,
        ),
        builder: (context, child) => PhoneFrame(child: child!),
        home: AnimatedBuilder(
          animation: store,
          builder: (_, _) => store.profile == null
              ? Welcome(store: store)
              : Home(store: store),
        ),
      );
    },
  );
}

class Welcome extends StatefulWidget {
  final AppStore store;
  const Welcome({super.key, required this.store});
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  final name = TextEditingController();
  final form = GlobalKey<FormState>();
  String kind = 'Walk', zone = 'Asia/Kolkata';
  int minutes = 10, goal = 3;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.all(26),
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.blur_on_rounded, color: accent(context), size: 30),
                  SizedBox(width: 9),
                  Text(
                    'reptogether',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.8,
                    ),
                  ),
                  Spacer(),
                  pill('BETA'),
                ],
              ),
              SizedBox(height: 24),
              eyebrow('YOUR PACE. YOUR PEOPLE.'),
              SizedBox(height: 12),
              title('Big energy.\nSmall beginnings.', size: 36),
              SizedBox(height: 15),
              body(
                'A little movement. A crew in your corner.\nFind a rhythm that fits your actual life.',
              ),
              SizedBox(height: 16),
              Center(
                child: Column(
                  children: [
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: CustomPaint(
                        painter: OrbitPainter(.72, color: accent(context)),
                        child: Icon(
                          Icons.directions_walk_rounded,
                          size: 58,
                          color: accent(context),
                        ),
                      ),
                    ),
                    SizedBox(height: 8),
                    pill('EVERY REP COUNTS'),
                  ],
                ),
              ),
              SizedBox(height: 20),
              TextFormField(
                controller: name,
                maxLength: 40,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'What should we call you?',
                  counterText: '',
                ),
                validator: (s) => s == null || s.trim().isEmpty
                    ? 'Add a name to get started.'
                    : null,
              ),
              SizedBox(height: 20),
              eyebrow('WHAT FEELS LIKE YOU?'),
              SizedBox(height: 8),
              Wrap(
                runSpacing: 12,
                spacing: 8,
                children:
                    kinds
                        .map<Widget>(
                          (k) => SelectionChip(
                            label: k,
                            icon: kindIcon(k),
                            selected: kind == k,
                            onSelected: (_) => setState(() => kind = k),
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
              eyebrow('A LITTLE TIME IS ENOUGH'),
              SizedBox(height: 8),
              Wrap(
                runSpacing: 12,
                spacing: 8,
                children:
                    [5, 10, 20]
                        .map<Widget>(
                          (n) => SelectionChip(
                            label: '$n min',
                            selected: minutes == n,
                            onSelected: (_) => setState(() => minutes = n),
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
              SizedBox(height: 18),
              Row(
                children: [
                  Expanded(child: body('Movement days per week')),
                  IconButton(
                    onPressed: goal > 1 ? () => setState(() => goal--) : null,
                    icon: Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '$goal',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: goal < 7 ? () => setState(() => goal++) : null,
                    icon: Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              DropdownButtonFormField<String>(
                initialValue: zone,
                decoration: InputDecoration(labelText: 'Time zone'),
                isExpanded: true,
                items:
                    [
                          'Asia/Kolkata',
                          'UTC',
                          'Europe/London',
                          'America/New_York',
                          'America/Los_Angeles',
                          'Asia/Singapore',
                          'Australia/Sydney',
                        ]
                        .map(
                          (z) => DropdownMenuItem(
                            value: z,
                            child: Text(zoneLabel(z)),
                          ),
                        )
                        .toList(),
                onChanged: (z) => setState(() => zone = z!),
              ),
              SizedBox(height: 18),
              Primary(
                widget.store.busy
                    ? 'Finding your rhythm…'
                    : 'Let’s find your rhythm',
                onTap: widget.store.busy
                    ? null
                    : () {
                        if (form.currentState!.validate()) {
                          attempt(
                            context,
                            () => widget.store.start(
                              Profile(
                                name: name.text.trim(),
                                kind: kind,
                                minutes: minutes,
                                goal: goal,
                                zone: zone,
                              ),
                            ),
                          );
                        }
                      },
              ),
              SizedBox(height: 12),
              body(
                widget.store.online
                    ? 'No signup. We create a private guest session. Keep this browser to keep your access.'
                    : 'Saved in this browser. No signup. Shared crews need a connection.',
              ),
              SizedBox(height: 10),
              body(
                'General movement suggestions, not medical advice. Choose a comfortable pace and stop if you feel pain.',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class Home extends StatefulWidget {
  final AppStore store;
  const Home({super.key, required this.store});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool showAllHistory = false;
  DateTime? reviewedDay;

  int tab = 0;
  bool inviteHandled = false;
  AppStore get s => widget.store;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final code = Uri.base.queryParameters['crew'];
      if (code != null && s.online && !inviteHandled) {
        inviteHandled = true;
        _crewDialog(join: true, initial: code);
      }
    });
  }

  Future<void> _refresh() => attempt(context, () => s.refresh());
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        const Positioned.fill(child: AmbientStars()),
        SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : Duration(milliseconds: 180),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: ListView(
                key: PageStorageKey('home-tab-$tab'),
                primary: false,
                physics: AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(24, 20, 24, 30),
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.blur_on_rounded,
                        color: accent(context),
                        size: 25,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'reptogether',
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.7,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Settings and privacy',
                        onPressed: _settings,
                        icon: ProfileAvatar(
                          name: s.profile!.name,
                          photo: s.profile!.photo,
                          radius: 17,
                        ),
                      ),
                    ],
                  ),
                  if (s.error != null)
                    Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.cloud_off_rounded,
                              color: Color(0xFFFFC59A),
                              size: 22,
                            ),
                            SizedBox(height: 10),
                            Text(
                              s.error!,
                              style: TextStyle(
                                color: Color(0xFFFFC59A),
                                height: 1.5,
                              ),
                            ),
                            SizedBox(height: 8),
                            body(
                              s.sessionUnavailable
                                  ? 'Your cached history is still visible. Start a new guest only if you want to clear this device’s cached session.'
                                  : 'Your saved history stays on screen. Retry when your connection is back.',
                            ),
                            TextButton(
                              onPressed: s.busy
                                  ? null
                                  : s.sessionUnavailable
                                  ? _replaceSession
                                  : _refresh,
                              child: Text(
                                s.sessionUnavailable
                                    ? 'Start a new guest'
                                    : 'Retry connection',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (s.busy)
                    Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  SizedBox(height: 28),
                  ...switch (tab) {
                    0 => _today(),
                    1 => _crew(),
                    _ => _progress(),
                  },
                ],
              ),
            ),
          ),
        ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Container(
        margin: EdgeInsets.fromLTRB(20, 0, 20, 12),
        padding: EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: Color(0xFF151D17),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: List.generate(
            3,
            (i) => Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() => tab = i),
                child: Semantics(
                  button: true,
                  selected: tab == i,
                  label: ['Today', 'Crew', 'Progress'][i],
                  excludeSemantics: true,
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : Duration(milliseconds: 220),
                    padding: EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: tab == i
                          ? accent(context).withValues(alpha: .12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          [
                            Icons.grid_view_rounded,
                            Icons.people_alt_rounded,
                            Icons.insights_rounded,
                          ][i],
                          color: tab == i ? accent(context) : muted,
                          size: 21,
                        ),
                        SizedBox(height: 4),
                        Text(
                          ['Today', 'Crew', 'Progress'][i],
                          style: TextStyle(
                            color: tab == i ? accent(context) : muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _today() {
    final comeback = s.stats.needsComeback;
    final goal = s.profile!.goal;
    final day = reviewedDay ?? s.now;
    final isToday = dayKey(day) == dayKey(s.now);
    final logs = s.activities.where((a) => a.date == dayKey(day)).toList();
    return [
      eyebrow('EVERY REP MOVES YOU FORWARD'),
      SizedBox(height: 10),
      title(
        isToday && logs.isNotEmpty
            ? 'Today counted, ${s.profile!.name.split(' ').first}.'
            : 'Hey ${s.profile!.name.split(' ').first},\nlet’s make a little move.',
        size: 31,
      ),
      SizedBox(height: 18),
      if (isToday && logs.isEmpty)
        Primary(
          comeback
              ? 'Take 5 minutes for you'
              : 'Start my ${s.profile!.minutes}-min move',
          icon: Icons.play_arrow_rounded,
          onTap: s.busy
              ? null
              : () => _session(comeback ? 5 : s.profile!.minutes),
        ),
      if (isToday && logs.isNotEmpty) ...[
        Panel(
          glow: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: accent(context)),
                  const SizedBox(width: 10),
                  Expanded(child: title('Today complete', size: 24)),
                ],
              ),
              const SizedBox(height: 10),
              body(
                '${logs.fold<int>(0, (total, a) => total + a.minutes)} minutes · ${logs.length} session${logs.length == 1 ? '' : 's'} · one movement day',
              ),
              const SizedBox(height: 10),
              body('Your weekly progress is updated. You can finish here.'),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: s.busy ? null : () => _session(s.profile!.minutes),
                icon: const Icon(Icons.add),
                label: const Text('Add another session'),
              ),
            ],
          ),
        ),
      ],
      if (!isToday)
        body(
          '${dayKey(day)} · ${logs.length} recorded moves. Return to today to start a session.',
        ),
      SizedBox(height: 18),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Your rhythm this week',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                pill('${s.credit} / $goal DAYS'),
              ],
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) {
                final d = DateTime(
                  monday(s.now).year,
                  monday(s.now).month,
                  monday(s.now).day + i,
                );
                return Expanded(
                  child: DayMarker(
                    key: ValueKey('day-${dayKey(d)}'),
                    date: d,
                    today: s.now,
                    selected: day,
                    done: s.stats.dates.contains(dayKey(d)),
                    onTap: () => setState(() => reviewedDay = d),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
      if (!isToday) ...[
        section(
          'Recorded on ${dayKey(day)}',
          '${logs.fold<int>(0, (total, a) => total + a.minutes)} min',
        ),
        if (logs.isEmpty) body('No activity is recorded for this date.'),
        ...logs.map(
          (a) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: body('${a.kind}: ${a.minutes} min'),
          ),
        ),
      ],
      if (isToday && logs.isEmpty) ...[
        section(
          comeback ? 'Your comeback starts small' : 'Made for your today',
          comeback ? 'NO RESET NEEDED' : '${s.profile!.minutes} MIN',
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(kindIcon(s.profile!.kind), color: accent(context)),
                  SizedBox(width: 10),
                  Expanded(
                    child: title(
                      '${s.profile!.kind} · ${s.profile!.minutes} min',
                      size: 20,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              body(
                comeback
                    ? 'Your progress is still here. Start gently and take breaks.'
                    : 'A familiar movement, at your pace. Rest whenever you need.',
              ),
              TextButton(
                onPressed: s.busy ? null : _manual,
                child: Text('Already moved? Log it here'),
              ),
            ],
          ),
        ),
      ],
      if (isToday && logs.isNotEmpty)
        TextButton(
          onPressed: s.busy ? null : _manual,
          child: const Text('Log a separate activity'),
        ),
      section('Better with your people', 'YOUR CREW'),
      InkWell(
        onTap: () => setState(() => tab = 1),
        borderRadius: BorderRadius.circular(22),
        child: Panel(
          child: Row(
            children: [
              Icon(Icons.people_alt_rounded, color: accent(context), size: 28),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.crew.isNotEmpty
                          ? s.crew['name'].toString()
                          : 'Small moves. Shared wins.',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 5),
                    body(
                      s.online
                          ? 'Bring your friends into the journey.'
                          : 'A space for your future crew.',
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: muted, size: 18),
            ],
          ),
        ),
      ),
      SizedBox(height: 22),
      Center(child: body('Rest counts as looking after yourself.')),
    ];
  }

  List<Widget> _crew() {
    final sample = !s.online;
    final c = s.crew;
    if (sample) {
      return [
        eyebrow('SAME JOURNEY. DIFFERENT PACES.'),
        SizedBox(height: 12),
        title('Your crew', size: 28),
        SizedBox(height: 22),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.people_alt_outlined, color: accent(context), size: 40),
              SizedBox(height: 16),
              title('Shared progress starts here', size: 22),
              SizedBox(height: 12),
              body(
                'You can start moving on your own today. Shared crews are available when this app is connected. Your personal progress stays on this device.',
              ),
              SizedBox(height: 18),
              Primary(
                'Take a little time for me',
                onTap: () => _session(s.profile!.minutes),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        CompanionEntry(store: s),
      ];
    }
    if (!sample && c.isEmpty) {
      return [
        eyebrow('SAME JOURNEY. DIFFERENT PACES.'),
        SizedBox(height: 10),
        title('Your people.\nYour little push.', size: 36),
        SizedBox(height: 20),
        Panel(
          glow: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.people_alt_rounded, color: accent(context), size: 46),
              SizedBox(height: 18),
              title('Start a crew', size: 26),
              SizedBox(height: 12),
              body(
                'Up to 8 friends, each with their own goal. Every completed movement day brings your crew closer.',
              ),
              SizedBox(height: 22),
              Primary(
                'Create my crew',
                onTap: s.busy ? null : () => _crewDialog(),
              ),
              SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: s.busy ? null : () => _crewDialog(join: true),
                  child: Text('I have an invite code'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        CompanionEntry(store: s),
      ];
    }
    final members = (c['members'] as List)
        .map((m) => Map<String, dynamic>.from(m as Map))
        .toList();
    final count = (c['credit'] as num).toInt(),
        target = (c['target'] as num).toInt();
    return [
      eyebrow('SAME JOURNEY. DIFFERENT PACES.'),
      SizedBox(height: 10),
      title(sample ? 'The little\nmove club.' : c['name'].toString(), size: 37),
      SizedBox(height: 12),
      body(
        sample
            ? 'Sample crew · Ari and Sam are fictional. Their activity is simulated; your own progress is real and local.'
            : 'Everyone has their own goal. Every movement day helps. Crew week follows ${zoneLabel(c['zone'].toString())}.',
      ),
      SizedBox(height: 22),
      Panel(
        glow: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            pill('THIS WEEK’S SHARED JOURNEY'),
            SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 55,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 12, left: 8),
                    child: body('/ $target movement days'),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: target == 0
                    ? 0
                    : (count / target).clamp(0, 1).toDouble(),
                minHeight: 9,
                color: accent(context),
                backgroundColor: Colors.white12,
              ),
            ),
            SizedBox(height: 16),
            body(
              'One credit per person, per day. Each contribution is capped at their weekly goal.',
            ),
            if (!sample) ...[
              SizedBox(height: 15),
              Primary(
                'Copy crew invite',
                icon: Icons.link,
                onTap: () async {
                  try {
                    await s.refresh();
                  } catch (e) {
                    if (mounted) message(context, e.toString());
                    return;
                  }
                  if (!mounted) return;
                  if (s.crew['invite_code'] is! String) {
                    message(context, 'Join a crew before copying an invite.');
                    return;
                  }
                  final uri = Uri.base.replace(
                    queryParameters: {'crew': s.crew['invite_code'].toString()},
                  );
                  try {
                    await Clipboard.setData(
                      ClipboardData(text: uri.toString()),
                    );
                    if (mounted) {
                      message(
                        context,
                        'Invite copied · code ${s.crew['invite_code']}',
                      );
                    }
                  } catch (_) {
                    if (mounted) {
                      message(
                        context,
                        'Clipboard unavailable. Use the invite code below.',
                      );
                    }
                  }
                },
              ),
              SizedBox(height: 12),
              SelectableText(
                'Single-use invite · ${c['invite_code']}',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 20),
      CrewMission(members: members),
      section('Everyone’s showing up', '${members.length} PEOPLE'),
      ...members.map(
        (m) => Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Panel(
            child: Row(
              children: [
                ProfileAvatar(
                  name: m['name'].toString(),
                  photo: m['photo']?.toString() ?? '',
                ),
                SizedBox(width: 13),
                Expanded(
                  child: Text(
                    m['name'].toString(),
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                pill('${m['credit']} / ${m['goal']} days'),
              ],
            ),
          ),
        ),
      ),
      if (sample) ...[
        SizedBox(height: 12),
        body(
          'Shared crews are unavailable in this offline preview. Your personal progress stays on this device.',
        ),
      ] else ...[
        section('A little encouragement', 'LATEST MOVES'),
        if ((c['feed'] as List).isEmpty)
          body(
            'Your first shared win is waiting. Complete a session to get things moving.',
          ),
        ...(c['feed'] as List).map(
          (f) => Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Row(
                children: [
                  Icon(kindIcon(f['kind'].toString()), color: accent(context)),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${f['name']} · ${f['kind']}',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        body('${f['minutes']} min · ${f['local_date']}'),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cheer this activity',
                    onPressed: s.busy || f['cheered'] == true
                        ? null
                        : () => attempt(
                            context,
                            () => s.cheer(f['id'].toString()),
                          ),
                    icon: Icon(
                      f['cheered'] == true
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: f['cheered'] == true ? accent(context) : muted,
                    ),
                  ),
                  Text('${f['cheers']}', style: TextStyle(color: muted)),
                ],
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: s.busy ? null : () => _leaveCrew(),
          child: Text('Leave this crew', style: TextStyle(color: muted)),
        ),
        if (c['canDelete'] == true)
          OutlinedButton.icon(
            onPressed: s.busy ? null : () => _leaveCrew(delete: true),
            icon: const Icon(Icons.group_remove_outlined),
            label: const Text('Delete crew for everyone'),
          ),
      ],
      const SizedBox(height: 20),
      CompanionEntry(store: s),
    ];
  }

  List<Widget> _progress() {
    final stats = s.stats;
    final sorted = [...s.activities]..sort((a, b) => b.date.compareTo(a.date));
    return [
      title('Your progress', size: 32),
      SizedBox(height: 14),
      body(
        'Every small effort stays with you. A missed day doesn’t erase the journey.',
      ),
      const SizedBox(height: 20),
      Panel(
        glow: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            eyebrow('YOUR WEEK'),
            const SizedBox(height: 12),
            title(
              '${stats.weeklyDays} days · ${stats.weeklyMinutes} minutes',
              size: 25,
            ),
            const SizedBox(height: 10),
            body(stats.weeklyInsight),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            eyebrow('NEXT MILESTONE'),
            const SizedBox(height: 8),
            body(stats.nextMilestone),
          ],
        ),
      ),
      section('The little wins', '${s.activities.length} MOVES'),
      if (sorted.isEmpty)
        Panel(
          child: Column(
            children: [
              Icon(Icons.spa_outlined, color: accent(context), size: 38),
              SizedBox(height: 14),
              title('Your first win is ahead.', size: 22),
              SizedBox(height: 10),
              body('A five-minute walk is a perfectly good beginning.'),
            ],
          ),
        ),
      ...sorted
          .take(showAllHistory ? sorted.length : 3)
          .map(
            (a) => Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(kindIcon(a.kind), color: accent(context)),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${a.kind} · ${a.minutes} min',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              body(
                                '${a.date} · ${a.source == 'timer' ? 'in-app timer' : 'self-reported'}',
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Activity options',
                          onSelected: (v) {
                            if (v == 'edit') {
                              _reflection(a);
                            } else {
                              _delete(a);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit reflection'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete activity'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (a.reflection.isNotEmpty) ...[
                      SizedBox(height: 14),
                      Text(
                        a.reflection,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: muted, height: 1.5),
                      ),
                      TextButton(
                        onPressed: () => _reflection(a),
                        child: Text('Read / edit reflection'),
                      ),
                    ] else
                      TextButton(
                        onPressed: () => _reflection(a),
                        child: Text(
                          '+ Add a reflection',
                          style: TextStyle(
                            color: accent(context),
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      const SizedBox(height: 24),
      WeekRecap(stats: stats, profile: s.profile!),
      if (sorted.length > 3)
        TextButton(
          onPressed: () => setState(() => showAllHistory = !showAllHistory),
          child: Text(
            showAllHistory
                ? 'Show recent activities'
                : 'View all ${sorted.length} activities',
          ),
        ),
      section('Your totals', 'ALL TIME'),
      SizedBox(height: 22),
      Panel(
        child: LayoutBuilder(
          builder: (context, bounds) => Wrap(
            spacing: 16,
            runSpacing: 20,
            children: [
              for (final metric in [
                ('${stats.dates.length}', 'Movement days'),
                ('${stats.minutes}', 'Total minutes'),
                ('${stats.currentStreak}', 'Current streak'),
                ('${stats.bestStreak}', 'Best streak'),
              ])
                SizedBox(
                  width: (bounds.maxWidth - 16) / 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          metric.$1,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      body(metric.$2),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      section(
        'Your milestone collection',
        '${stats.milestones.where((m) => m.earned).length} EARNED',
      ),
      ExpansionTile(
        key: const PageStorageKey('progress-milestones'),
        title: const Text('View milestones'),
        children: [MilestoneGrid(stats: stats)],
      ),
    ];
  }

  Future<void> _leaveCrew({bool delete = false}) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(delete ? 'Delete this crew?' : 'Leave this crew?'),
        content: Text(
          delete
              ? 'This removes the crew, invitations and shared conversation for everyone. Personal workouts and reflections stay saved.'
              : 'You will lose access to its conversation. Your workouts stay saved. If you are the last member, the empty crew is deleted; otherwise ownership passes to a remaining member.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Keep crew'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(delete ? 'Delete crew' : 'Leave crew'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      await attempt(context, delete ? s.deleteCrew : s.leave);
    }
  }

  Future<void> _session(int minutes) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SessionScreen(store: s, minutes: minutes),
      ),
    );
    if (result == true && mounted) {
      message(context, 'That little move counts. Your progress is saved.');
      setState(() => tab = 2);
    }
  }

  Future<void> _manual() async {
    final id = newId();
    final minutes = TextEditingController(text: s.profile!.minutes.toString());
    String kind = s.profile!.kind;
    DateTime date = DateTime(s.now.year, s.now.month, s.now.day);
    final form = GlobalKey<FormState>();
    ModalRoute<dynamic>? modal;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: card,
      builder: (sheet) {
        modal = ModalRoute.of(sheet);
        return StatefulBuilder(
          builder: (_, update) => Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              MediaQuery.viewInsetsOf(sheet).bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    title('Log an activity', size: 26),
                    SizedBox(height: 12),
                    body(
                      'Today or a day you forgot to log. This is self-reported, not synced from a wearable.',
                    ),
                    SizedBox(height: 18),
                    Wrap(
                      runSpacing: 12,
                      spacing: 8,
                      children: {...kinds, s.profile!.kind}
                          .map<Widget>(
                            (k) => SelectionChip(
                              label: k,
                              selected: k == kind,
                              onSelected: (_) => update(() => kind = k),
                            ),
                          )
                          .toList(),
                    ),
                    SizedBox(height: 14),
                    OutlinedButton.icon(
                      icon: Icon(Icons.calendar_today_outlined, size: 17),
                      label: Text('Activity date · ${dayKey(date)}'),
                      onPressed: s.busy
                          ? null
                          : () async {
                              final today = DateTime(
                                s.now.year,
                                s.now.month,
                                s.now.day,
                              );
                              final picked = await showDatePicker(
                                context: sheet,
                                initialDate: date,
                                firstDate: today.subtract(Duration(days: 365)),
                                lastDate: today,
                                helpText: 'WHEN DID YOU MOVE?',
                              );
                              if (picked != null && sheet.mounted) {
                                update(() => date = picked);
                              }
                            },
                    ),
                    SizedBox(height: 14),
                    TextFormField(
                      controller: minutes,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: 'Minutes'),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        return n == null || n < 1 || n > 2147483647
                            ? 'Enter a positive whole number of minutes.'
                            : null;
                      },
                    ),
                    SizedBox(height: 20),
                    Primary(
                      'Save my move',
                      onTap: () async {
                        if (!form.currentState!.validate() || s.busy) return;
                        final duplicate = s.activities.any(
                          (a) =>
                              a.kind == kind &&
                              a.date == dayKey(date) &&
                              a.minutes == int.parse(minutes.text),
                        );
                        if (duplicate) {
                          final another = await showDialog<bool>(
                            context: sheet,
                            builder: (d) => AlertDialog(
                              title: const Text('Log a separate session?'),
                              content: Text(
                                'You already logged $kind for ${minutes.text} minutes on ${dayKey(date)}. Add this only if it was another workout. Movement-day credit still counts once.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(d, false),
                                  child: const Text('Go back'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(d, true),
                                  child: const Text('Add separate session'),
                                ),
                              ],
                            ),
                          );
                          if (another != true || !sheet.mounted || s.busy) {
                            return;
                          }
                        }
                        await attempt(sheet, () async {
                          await s.log(
                            Activity(
                              id: id,
                              clientId: id,
                              kind: kind,
                              minutes: int.parse(minutes.text),
                              date: dayKey(date),
                            ),
                          );
                          if (sheet.mounted) Navigator.pop(sheet);
                          if (mounted) {
                            setState(() => tab = 2);
                            message(
                              context,
                              'Move saved. Nice work showing up.',
                            );
                          }
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    await modal?.completed;
    minutes.dispose();
  }

  Future<void> _reflection(Activity a) async {
    final text = TextEditingController(text: a.reflection);
    ModalRoute<dynamic>? modal;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: card,
      builder: (sheet) {
        modal = ModalRoute.of(sheet);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.viewInsetsOf(sheet).bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title('How did that feel?', size: 27),
                SizedBox(height: 10),
                body('Private to you. A sentence or a whole page—your call.'),
                SizedBox(height: 18),
                TextField(
                  controller: text,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 10000,
                  keyboardType: TextInputType.multiline,
                  decoration: InputDecoration(
                    hintText:
                        'A little lighter? More energized? Just glad you went?',
                  ),
                ),
                SizedBox(height: 16),
                Primary(
                  'Save reflection',
                  onTap: () => attempt(sheet, () async {
                    await s.reflect(a, text.text);
                    if (sheet.mounted) Navigator.pop(sheet);
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
    await modal?.completed;
    text.dispose();
  }

  Future<void> _delete(Activity a) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Remove this activity?'),
        content: Text(
          'Your totals and crew contribution will update. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Remove'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) await attempt(context, () => s.delete(a));
  }

  Future<void> _crewDialog({bool join = false, String initial = ''}) async {
    final text = TextEditingController(text: initial);
    ModalRoute<dynamic>? modal;
    await showDialog<void>(
      context: context,
      builder: (c) {
        modal = ModalRoute.of(c);
        return AlertDialog(
          title: Text(join ? 'Join your people' : 'Name your crew'),
          content: TextField(
            controller: text,
            maxLength: join ? 12 : 40,
            decoration: InputDecoration(
              hintText: join
                  ? '12-character invite code'
                  : 'The little move club',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (text.text.trim().isEmpty || s.busy) return;
                attempt(c, () async {
                  await s.crewAction(
                    join ? 'join' : 'create',
                    text.text.trim(),
                  );
                  if (c.mounted) Navigator.pop(c);
                });
              },
              child: Text(join ? 'Join crew' : 'Create crew'),
            ),
          ],
        );
      },
    );
    await modal?.completed;
    text.dispose();
  }

  Future<void> _replaceSession() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Start a new guest?'),
        content: Text(
          'This clears the cached profile and history on this device. It does not delete data on an unavailable server. There is currently no account recovery.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Keep cached history'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Start fresh'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) {
      await attempt(context, () => s.forgetUnavailableSession());
    }
  }

  Future<void> _settings() async {
    final profile = s.profile!;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: card,
      isScrollControlled: true,
      builder: (c) => AnimatedBuilder(
        animation: s,
        builder: (c, _) => SheetPage(
          label: 'Settings',
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ProfileAvatar(
                        name: s.profile!.name,
                        photo: s.profile!.photo,
                      ),
                      title: Text(s.profile!.name),
                      subtitle: const Text('Change profile photo'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ProfilePhotoScreen(store: s),
                        ),
                      ),
                    ),
                    SizedBox(height: 14),
                    Primary(
                      'Adjust my rhythm',
                      icon: Icons.tune_rounded,
                      onTap: s.busy
                          ? null
                          : () async {
                              Navigator.pop(c);
                              await showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: card,
                                builder: (_) => ProfileEditor(store: s),
                              );
                            },
                    ),
                    SizedBox(height: 24),
                    title('Make it yours', size: 22),
                    SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: themeAccents.entries
                          .map(
                            (entry) => ChoiceChip(
                              label: Text(
                                entry.key == 'lime'
                                    ? 'Original'
                                    : sentenceLabel(entry.key),
                              ),
                              avatar: Icon(
                                Icons.circle,
                                color: entry.value,
                                size: 16,
                              ),
                              selected: s.themeKey == entry.key,
                              selectedColor: accent(c),
                              checkmarkColor: ink,
                              labelStyle: TextStyle(
                                color: s.themeKey == entry.key ? ink : white,
                              ),
                              onSelected: (_) => s.setTheme(entry.key),
                            ),
                          )
                          .toList(),
                    ),
                    SizedBox(height: 20),
                    if (const bool.fromEnvironment('SHOW_PREVIEW_TOOLS'))
                      ExpansionTile(
                        title: const Text('Preview tools'),
                        subtitle: const Text(
                          'Try a second guest on this browser',
                        ),
                        children: [
                          body(
                            'Guest space: ${s.guestSpace}. Two spaces let you try a crew without passwords. Both are accessible to anyone using this browser.',
                          ),
                          TextButton.icon(
                            icon: Icon(Icons.switch_account_outlined),
                            label: Text(
                              s.guestSpace == 'first'
                                  ? 'Use second guest space'
                                  : 'Back to first guest space',
                            ),
                            onPressed: s.busy
                                ? null
                                : () async {
                                    Navigator.pop(c);
                                    await attempt(context, s.switchGuestSpace);
                                  },
                          ),
                          SizedBox(height: 12),
                        ],
                      ),
                    CompanionEntry(store: s),
                    ExpansionTile(
                      title: Text('Privacy and data'),
                      children: [
                        body(
                          'Weekly goal: ${profile.goal} movement days\nTime zone: ${zoneLabel(profile.zone)}\nReflections stay private. Crew members see your name, activities and shared progress.',
                        ),
                        SizedBox(height: 14),
                        body(
                          s.online
                              ? 'Access uses a guest token saved in this browser. Clearing browser storage loses access. Don’t use a shared browser for private reflections.'
                              : 'Your progress is saved in this browser. Clearing browser storage removes it. Shared crews become available when the service is connected.',
                        ),
                        SizedBox(height: 14),
                        body(
                          'Guided activities are general suggestions, not personalized clinical or professional coaching. Take breaks and skip any movement that hurts.',
                        ),
                        SizedBox(height: 20),
                      ],
                    ),
                    SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: s.busy
                          ? null
                          : () async {
                              final yes = await showDialog<bool>(
                                context: c,
                                builder: (d) => AlertDialog(
                                  title: Text('Delete your data?'),
                                  content: Text(
                                    s.online
                                        ? 'This removes your server profile, activities, reflections and membership. It cannot be undone.'
                                        : 'This clears your local profile and activities. It cannot be undone.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(d, false),
                                      child: Text('Keep my data'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(d, true),
                                      child: Text('Delete'),
                                    ),
                                  ],
                                ),
                              );
                              if (yes == true && c.mounted) {
                                await attempt(c, () async {
                                  await s.reset();
                                  if (c.mounted) Navigator.pop(c);
                                });
                              }
                            },
                      child: Text('Delete my data and start fresh'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SessionScreen extends StatefulWidget {
  final AppStore store;
  final int minutes;
  const SessionScreen({super.key, required this.store, required this.minutes});
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  final clock = Stopwatch();
  late final Timer tick;
  final id = newId();
  bool saving = false;
  @override
  void initState() {
    super.initState();
    clock.start();
    tick = Timer.periodic(Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    tick.cancel();
    clock.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = clock.elapsed.inSeconds;
    final seconds = math.max(0, widget.minutes * 60 - elapsed);
    final kind = widget.store.profile!.kind;
    final ratio = (elapsed / (widget.minutes * 60)).clamp(0.0, 1.0);
    final stage = ratio < .2
        ? 'Ease into it'
        : ratio < .8
        ? 'Find your comfortable rhythm'
        : 'Slow down. Breathe out.';
    final instructions = switch (kind) {
      'Walk' => [
        'Start with an easy stroll. Relax your shoulders.',
        'Walk at a pace where you can comfortably talk.',
        'Slow to an easy stroll and notice your breathing.',
      ],
      'Mobility' => [
        'Gently roll your shoulders. Move within a comfortable range.',
        'Alternate gentle shoulder circles, ankle circles and easy standing reaches.',
        'Let your arms relax and take a few comfortable breaths.',
      ],
      'Strength' => [
        'Walk gently on the spot to warm up.',
        'Try a few comfortable chair sit-to-stands and wall push-ups. Rest between sets; skip anything uncomfortable.',
        'Walk slowly, relax your shoulders and breathe.',
      ],
      _ => [
        'Choose a familiar movement and start gently.',
        'Continue at a comfortable pace. Take breaks whenever you need.',
        'Ease to a stop and take a comfortable breath.',
      ],
    };
    return Scaffold(
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(22, 12, 22, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Primary(
                saving
                    ? 'Saving your move…'
                    : elapsed < 60
                    ? 'Finish after one minute'
                    : 'Finish & save my move',
                icon: Icons.check_rounded,
                onTap: saving || elapsed < 60
                    ? null
                    : () async {
                        clock.stop();
                        setState(() => saving = true);
                        try {
                          await widget.store.log(
                            Activity(
                              id: id,
                              clientId: id,
                              kind: kind,
                              minutes: math.max(1, elapsed ~/ 60),
                              date: dayKey(widget.store.now),
                              source: 'timer',
                            ),
                          );
                          if (context.mounted) Navigator.pop(context, true);
                        } catch (e) {
                          if (context.mounted) message(context, e.toString());
                        } finally {
                          if (mounted) setState(() => saving = false);
                        }
                      },
              ),
              SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: saving
                      ? null
                      : () => setState(() {
                          clock.isRunning ? clock.stop() : clock.start();
                        }),
                  child: Text(
                    clock.isRunning
                        ? 'Pause for a moment'
                        : 'Resume when you’re ready',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: Container(
        alignment: Alignment.center,
        child: SizedBox(
          width: 440,
          child: SafeArea(
            child: ListView(
              padding: EdgeInsets.all(28),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'End without saving',
                      onPressed: saving
                          ? null
                          : () async {
                              clock.stop();
                              final yes = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: Text('Leave this session?'),
                                  content: Text(
                                    'This session will not be saved.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, false),
                                      child: Text('Stay'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(c, true),
                                      child: Text('Leave'),
                                    ),
                                  ],
                                ),
                              );
                              if (yes == true && context.mounted) {
                                Navigator.pop(context, false);
                              } else {
                                clock.start();
                              }
                            },
                      icon: Icon(Icons.close),
                    ),
                    Spacer(),
                    pill('$kind · ${widget.minutes} MIN'),
                  ],
                ),
                SizedBox(height: 20),
                eyebrow('THIS TIME IS YOURS'),
                SizedBox(height: 14),
                title('A little movement.\nA little more you.', size: 30),
                SizedBox(height: 22),
                Center(
                  child: SizedBox(
                    width: 220,
                    height: 220,
                    child: CustomPaint(
                      painter: OrbitPainter(ratio, color: accent(context)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            kindIcon(kind),
                            color: accent(context),
                            size: 35,
                          ),
                          SizedBox(height: 15),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                              style: TextStyle(
                                fontSize: 52,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -2,
                              ),
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                          Text(
                            clock.isRunning
                                ? 'ONE LITTLE MOMENT AT A TIME'
                                : 'TAKE YOUR TIME',
                            style: TextStyle(
                              color: muted,
                              fontSize: 9,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 22),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      pill('NO EQUIPMENT'),
                      SizedBox(height: 14),
                      title(stage, size: 23),
                      SizedBox(height: 12),
                      body(
                        instructions[ratio < .2
                            ? 0
                            : ratio < .8
                            ? 1
                            : 2],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 22),
                body(
                  'Only elapsed whole minutes are saved. Stop if anything hurts; you don’t need to finish the timer.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class OrbitPainter extends CustomPainter {
  final double progress;
  final Color color;
  OrbitPainter(this.progress, {this.color = lime});
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero),
        radius = math.min(size.width, size.height) / 2 - 9;
    final bg = Paint()
      ..color = color.withValues(alpha: .08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9;
    canvas.drawCircle(center, radius, bg);
    canvas.drawCircle(
      center,
      radius - 15,
      Paint()
        ..color = color.withValues(alpha: .08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final track = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0, 1),
      false,
      track,
    );
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * (radius - 24),
        1,
        Paint()..color = Colors.white24,
      );
    }
  }

  @override
  bool shouldRepaint(OrbitPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
