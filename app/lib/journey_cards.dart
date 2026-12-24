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
          stats.weeklyDays == 0
              ? 'Your next little win\nis waiting.'
              : 'You made time\nfor yourself.',
          style: TextStyle(
            fontSize: 23,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
        SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            pill('${stats.weeklyDays} MOVEMENT DAYS'),
            pill('${stats.weeklyMinutes} MINUTES'),
          ],
        ),
        SizedBox(height: 18),
        body(
          'A small story worth sharing. Only your weekly totals go into the recap—never your reflections.',
        ),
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
