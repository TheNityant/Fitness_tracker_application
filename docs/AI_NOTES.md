# AI development notes

## Actual use

ChatGPT inspected the original Habit Tracker source, compared branch contents, identified broken state/API/identity flows, proposed a focused beginner fitness concept, and generated/refined implementation and tests. The owner chose the direction, required AWS for backend/database, required the original repository to remain unchanged, and authorized the copy into the fitness repository before cleanup.

Key instructions included: preserve the exact source before deletion; keep the original repository read-only; use a mobile layout even on desktop per the challenge; make friends and return-after-a-break central; and provide a runnable Flutter web build with deployment instructions.

Activity timers use curated general movement suggestions. Optional companion conversations now call a configured configured primary or Nebius Nemotron text model, and the web voice path uses Gemini Live. Unconfigured services show an unavailable state; no AI replies or friends are simulated. Connected crews use actual backend records. There is no wearable sync or exercise detection.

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

## Preview redesign and companion work

The owner requested public Astryx/21st references and Unslop/Hallmark review methods; authenticated 21st MCP was unavailable and the owner explicitly approved public references. Unslop by Damir Sokolovsky (CC BY 4.0) and Hallmark by Together AI (MIT) informed the redesign; credits/pinned revisions and the execution checklist are in docs/design/EXECUTION.md. Their HTML/CSS lint is not represented as Flutter verification. The user’s required mobile-only layout and original dark/lime default take precedence over desktop/landing-page patterns.

The implementation adds optional persisted accent themes, compact progress summaries, selectable day review, single-use crew invitations, member-only messages, and independently consented Milo/Sage AI histories. Gemini Live was chosen for the direct speech path to reduce separate STT/LLM/TTS integrations. OpenRouter remains a text option; native Gemini text supports a one-key local setup. No real provider credentials or paid live model calls were used during development. Provider HTTP fixtures, PCM/protocol tests and actual Flutter raster captures are verification artifacts, not evidence of live speech quality or health coaching accuracy.

A fresh-context review identified day/navigation semantics, controls buried in Settings, keyboard-hidden errors and reply discovery. Those were addressed in the functionality pass. CI also caught a truncated published UI file; its full content was restored and its Git blob hash compared with the locally analysed file. This is recorded rather than concealed as a clean first attempt.


The user subsequently replaced Gemini text fallback with Nebius Token Factory `nvidia/Nemotron-3_5-Lightning`. The backend now uses Nebius alone when no primary is configured, or once on transient primary failure. Gemini remains voice-only. Fixtures cover exact model/auth/history, bounded fallback and failure behavior; no live Nebius request is claimed.


The user chose to investigate Lambda + Supabase instead of an Amplify-native backend rewrite. The implementation keeps business routes and adds deployment/profile/migration infrastructure. A private fitness schema avoids exposing guest tables through Supabase's Data API. Session pooling is deliberate for this low-concurrency JDBC preview. No real Supabase/AWS resources or successful public URL are claimed from static/template/container checks.
