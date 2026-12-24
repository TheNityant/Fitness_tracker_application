# AI development notes

## Actual use

ChatGPT inspected the original Habit Tracker source, compared branch contents, identified broken state/API/identity flows, proposed a focused beginner fitness concept, and generated/refined implementation and tests. The owner chose the direction, required AWS for backend/database, required the original repository to remain unchanged, and authorized the copy into the fitness repository before cleanup.

Key instructions included: preserve the exact source before deletion; keep the original repository read-only; use a mobile layout even on desktop per the challenge; make friends and return-after-a-break central; and provide a runnable Flutter web build with deployment instructions.

The app **does not call a generative model at runtime**. Activity suggestions are a curated set. The fictional local crew is labelled sample data. Connected mode uses actual backend records. There is no wearable sync or exercise detection.

## Decisions and corrections to explain

- Replaced hardcoded user IDs/password login with anonymous guest identity and per-resource ownership.
- Used typed models and one state store instead of unrelated local and remote histories.
- Counted weekly distinct movement days rather than rewarding repeated logs.
- Preserved private reflection text; removed the old AI path that could replace it with a parsing error.
- Added retry-safe client IDs and a database uniqueness constraint.
- Kept automatic Google fitness sync out of the submission scope because access and verification are a separate project.
- Used separate local demo and connected modes, rather than silently simulating shared activity.

## Validation record

Refer to `VERIFICATION.md` and the current GitHub Actions run for checks actually completed. Tests being written does not mean they passed. Record human/browser feedback, manual fixes, user interviews and prompt changes here as they actually happen; none are invented.

## Interview preparation

Explain the full request path from Flutter action to API/session check to JDBC/migration-backed storage and refreshed UI. Be prepared to change a weekly goal or button label, explain the duplicate-submit constraint, discuss private reflections versus crew summaries, and identify the limits of unrecoverable guest sessions.

## Second optimization pass

The next authorized pass added preference editing, actual-history milestone/recap components, date selection for manual logs, recovery/error UI, motion preferences, query aggregation, crew capacity/cleanup and request limits. Tests cover actual behavior rather than claiming measured retention. No runtime model or health synchronization was added. The original Habit Tracker repository remains read-only.
