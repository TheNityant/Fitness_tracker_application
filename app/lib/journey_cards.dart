import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'design.dart';
import 'model.dart';

class WeekRecap extends StatelessWidget {
  final ProgressStats stats;
  final Profile profile;
  const WeekRecap({super.key, required this.stats, required this.profile});
  @override
  Widget build(BuildContext context) => Panel(
    glow: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: eyebrow('YOUR WEEK IN LITTLE WINS')),
            Icon(Icons.north_east_rounded, color: accent(context), size: 19),
          ],
        ),
        SizedBox(height: 18),
        Text(
          '${stats.weeklyDays} days, ${stats.weeklyMinutes} minutes',
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 8),
        body('Share your weekly totals. Your reflections stay private.'),
        SizedBox(height: 16),
        Primary(
          'Copy my weekly recap',
          icon: Icons.ios_share_rounded,
          onTap: () async {
            try {
              await Clipboard.setData(
                ClipboardData(text: stats.recap(profile)),
              );
              if (context.mounted) {
                message(
                  context,
                  'Recap copied. Paste it wherever you want to share.',
                );
              }
            } catch (_) {
              if (context.mounted) {
                message(
                  context,
                  'Clipboard unavailable. Try again from a supported browser.',
                );
              }
            }
          },
        ),
      ],
    ),
  );
}

class MilestoneGrid extends StatelessWidget {
  final ProgressStats stats;
  const MilestoneGrid({super.key, required this.stats});
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      children: [
        for (final m in stats.milestones)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Icon(
                  m.earned
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  color: m.earned ? accent(context) : muted,
                  size: 22,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.title,
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      SizedBox(height: 4),
                      body(m.description),
                    ],
                  ),
                ),
                Semantics(
                  label: m.earned ? 'Earned' : 'Not earned yet',
                  child: SizedBox(width: 1, height: 1),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class DayMarker extends StatelessWidget {
  final DateTime date, today, selected;
  final bool done;
  final VoidCallback onTap;
  const DayMarker({
    super.key,
    required this.date,
    required this.today,
    required this.selected,
    required this.done,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final current = dayKey(date) == dayKey(today),
        chosen = dayKey(date) == dayKey(selected);
    return Semantics(
      button: true,
      selected: chosen,
      label:
          '${dayKey(date)}${current ? ', today' : ''}, ${done ? 'completed' : 'no activity recorded'}',
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                Text(
                  ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1],
                  style: TextStyle(
                    color: current ? white : muted,
                    fontSize: 11,
                    decoration: current
                        ? TextDecoration.underline
                        : TextDecoration.none,
                    decorationColor: accent(context),
                    decorationThickness: 2,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 32,
                  height: 36,
                  decoration: BoxDecoration(
                    color: done
                        ? accent(context)
                        : chosen
                        ? accent(context).withValues(alpha: .1)
                        : Colors.white.withValues(alpha: .04),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: current
                          ? accent(context)
                          : chosen
                          ? white
                          : Colors.white10,
                      width: current ? 2 : 1,
                    ),
                  ),
                  child: Center(
                    child: done
                        ? const Icon(Icons.check, size: 16, color: ink)
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${date.day}',
                              style: TextStyle(
                                color: current ? white : muted,
                                fontSize: 11,
                                decoration: current
                                    ? TextDecoration.underline
                                    : TextDecoration.none,
                                decorationColor: accent(context),
                                decorationThickness: 2,
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shared participation uses actual member credits, never simulated activity.
class CrewMission extends StatelessWidget {
  final List<Map<String, dynamic>> members;
  const CrewMission({super.key, required this.members});
  @override
  Widget build(BuildContext context) {
    final showing = members
        .where((m) => ((m['credit'] as num?) ?? 0) > 0)
        .length;
    final complete = members.length > 1 && showing == members.length;
    return Panel(
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          eyebrow('THIS WEEK · ONE SMALL MOVE EACH'),
          const SizedBox(height: 12),
          title(
            complete
                ? 'You all showed up.'
                : 'Different moves. One shared win.',
            size: 24,
          ),
          const SizedBox(height: 10),
          body(
            members.length < 2
                ? 'Invite a friend to take this on together. Your own progress already counts.'
                : '$showing of ${members.length} members have moved this week. Any logged activity counts; nobody needs to match anyone else’s minutes.',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final member in members)
                pill(
                  '${((member['credit'] as num?) ?? 0) > 0 ? '✓ ' : ''}${member['name']}',
                ),
            ],
          ),
          const SizedBox(height: 12),
          body(
            'Based on current crew members and the crew’s week. Rest and return at your pace.',
          ),
        ],
      ),
    );
  }
}
