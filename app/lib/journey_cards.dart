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
            const Icon(Icons.north_east_rounded, color: lime, size: 19),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          stats.weeklyDays == 0
              ? 'Your next little win\nis waiting.'
              : 'You made time\nfor yourself.',
          style: const TextStyle(
            fontSize: 29,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            pill('${stats.weeklyDays} MOVEMENT DAYS'),
            pill('${stats.weeklyMinutes} MINUTES'),
          ],
        ),
        const SizedBox(height: 18),
        body(
          'A small story worth sharing. Only your weekly totals go into the recap—never your reflections.',
        ),
        const SizedBox(height: 16),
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
  Widget build(BuildContext context) => Column(
    children: stats.milestones
        .map(
          (m) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: (m.earned ? lime : muted).withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      m.earned
                          ? Icons.auto_awesome_rounded
                          : Icons.lock_outline_rounded,
                      color: m.earned ? lime : muted,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        body(m.description),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Semantics(
                    label: m.earned ? 'Earned' : 'Not earned yet',
                    child: Icon(
                      m.earned
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: m.earned ? lime : Colors.white24,
                      size: 17,
                    ),
                  ),
                ],
              ),
            ),
          ),
        )
        .toList(),
  );
}
