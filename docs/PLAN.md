# Build and release plan

## Product contract

For beginners who struggle to stay consistent, RepTogether makes a small move easy to start, makes progress visible, and lets friends contribute to a shared weekly goal at different fitness levels. A comeback is normal. This is a hypothesis for a pilot, not a claim of measured retention.

The recruiter explicitly says: “Design for mobile only. On a laptop, it should still look like a phone screen. No APK needed.” The app therefore caps its frame at 440 logical pixels; the phone layout remains usable on smaller screens. The required palette and Manrope are implemented.

## Source protection

The complete reference snapshot was first imported into **Fitness_tracker_application** as commit `82d5d0f`. All cleanup follows that commit. **HABIT_TRACKER-Full-Stack-app is unchanged.** No personal database, credentials or production endpoint is used.

## Start to midpoint

1. Preserve the original snapshot and attribution; separate app/backend/docs. Remove generic productivity, unfinished journal, native widget and media-upload paths.
2. Consolidate typed activity data and state; remove user 5, blanket preference clearing and hardcoded Render URLs. Replace passwords with server-issued guest sessions and enforce resource ownership.
3. Add explicit API errors and idempotent completion. Use migrations for a fresh database. Keep original journal text as a private reflection; cap at an explicit 10,000 characters with scrollable editing.
4. Prove the complete individual loop: onboarding → timed/manual movement → persisted activity → history/reflection → refresh. Local demo and API modes are explicit and separate.

**Midpoint acceptance:** a browser can complete and reload the individual loop, with no login or installation. This has to be tested against the release build, not merely inferred from source.

## Midpoint to feature complete

5. Support real crew create/join/leave, shareable invites, capped weekly contributions and idempotent cheers. Test two separate guests. Only fictional local-demo crew members may be simulated and they must be labelled.
6. Derive current/best streaks, distinct weekly days and minute totals from history. Handle duplicate requests, gaps, deletion, time-zone boundaries and rest. Offer a shorter session after three days away without removing achievements.
7. Implement the dark/lime visual system, large typography, progress rings, clear primary actions and floating navigation. Add motion only where it clarifies state; native transitions honor the user's platform motion preferences. Avoid decorative animations that obscure actions.
8. Keep coaching to curated general movement suggestions. No runtime AI generation, health sync, food logging, public leaderboard or camera judgement in this release. AI process notes describe actual development assistance.

## Feature complete to launch

9. Run analysis, behavior/widget tests, release compilation and backend tests. Check migrations on both local H2 and production PostgreSQL. Investigate every failed check; never label a build verified from a workflow file alone.
10. Manually test narrow phones, desktop phone frame, onscreen keyboard, 10,000-character reflections, browser back/reload, two guest sessions, offline errors, copy invite, deletion and redeployment persistence. Test Safari on an actual device when available.
11. Select AWS compute/database after confirming account access, budget and region. Validate Amplify token renewal if using its managed PostgreSQL; otherwise use a conventional AWS PostgreSQL deployment. Configure HTTPS, CORS, request limits, retention, privacy information, backups and monitoring before exposing the API publicly.
12. Build with the production API URL, deploy web assets to Vercel, and run the complete scenario in an incognito browser. Record the commit and rollback steps. Package source ZIP, README, one-page note, actual AI notes and a ≤3 minute demo. Check every shared link.

## What is implemented in source

- Mobile frame shared by every route/overlay and onboarding with movement type, time budget and weekly goal.
- A start action before the weekly summary, lime selection controls and fixed workout actions above the safe area.
- Local persistence and a separate connected API mode.
- Timed movement with pause/resume; manual self-reported logs.
- Private reflections, editing and activity deletion.
- History-derived progress, weekly recap, earned milestone cards, weekly credits and comeback choice.
- Editable goals/preferences and selected past-day logging.
- Error retry with cached history kept intact; explicit replacement of an unavailable guest session.
- API guest identity, crew membership, invitations and encouragement.
- Fresh migrations, PostgreSQL Compose configuration and verification workflow.

Build/test results belong in `docs/VERIFICATION.md`. Source implementation does not establish runtime readiness. AWS/Vercel services have not been provisioned by this code change.

## Remaining product work

Implemented in the second optimization pass: editable preferences without losing history; past-day logging; weekly recap copying without reflections; history-derived milestone cards; reduced-motion-aware tab/ring transitions; cached-history error recovery; per-instance write/guest limits; an 8-person crew cap; immediate cleanup of empty crews; and one weekly crew aggregation instead of a full-history query per member.

Remaining public-pilot work: account recovery/session expiry, distributed edge limits, retention policy, browser/device accessibility review, user interviews and measured retention. Guest sessions currently cannot be recovered after browser storage is cleared. Per-instance limits are not a substitute for deployment-wide protection. No AWS or Vercel resources have been provisioned.

The original journal's reported approximately 364-character failure was not reproduced: the inspected reference did not contain its functioning notebook editor. The new reflection editor/storage has an explicit 10,000-character contract and tests. This does not claim the original app's bug has been fixed.

## Deadline tradeoffs

The guide gives **26 December 2026, 11:59 PM IST**. Preserve working persistence, friend participation, comeback flow, mobile design and submission materials. Cut cosmetic rewards, advanced AI and extra integrations before cutting verification. Do not wait for an outside contributor's PR to complete the assignment.

## Resources used and to consult

- [Challenge guide](https://chatgpt.com/library?file_id=libfile_c105c3ba472881919350ca40b2c14042&account_id=personal): requirements and submission contract.
- [Pinned original source](https://github.com/TheNityant/HABIT_TRACKER-Full-Stack-app/tree/cff3f673de56233fc0da314469e93c3409e36f81): attribution and reference.
- [Flutter web deployment](https://docs.flutter.dev/deployment/web): release output and serving.
- [Flutter web FAQ](https://docs.flutter.dev/platform-integration/web/faq): browser/native differences.
- [Flutter testing](https://docs.flutter.dev/testing): widget and behavior checks.
- [Flutter Android Java/Gradle guidance](https://docs.flutter.dev/release/breaking-changes/android-java-gradle-migration-guide): separate Android build configuration.
- [Spring Boot database initialization](https://docs.spring.io/spring-boot/4.0/how-to/data-initialization.html): Flyway migration setup.
- [Vercel build configuration](https://vercel.com/docs/builds/configure-a-build): static asset deployment.
- [AWS Amplify PostgreSQL connections](https://docs.aws.amazon.com/amplify/latest/userguide/backend-database-connect.html): token-authenticated server access.
- [AWS Amplify pricing](https://aws.amazon.com/amplify/pricing/): allowances and limits, to recheck before provisioning.
- [AWS Java and RDS](https://docs.aws.amazon.com/elasticbeanstalk/latest/dg/java-rds.html): conventional AWS database alternative.
- [Google Health verification](https://developers.google.com/health/app-verification) and [Health Connect](https://developer.android.com/health-and-fitness/health-connect): later integrations, outside MVP.

Engagement framework application: Hook Model prompts → small action → meaningful progress/acknowledgment → next commitment; Fogg reduces effort; self-determination supports choice, competence and belonging. These inform design choices, not medical claims or proof that the app creates habits.

## Placement review after user feedback

| Feature | Placement and purpose | Ease of use |
| --- | --- | --- |
| Start / comeback | Today, before summary | One clear primary action; elapsed minutes saved |
| Weekly rhythm | Today, before movement details | Today outlined; completed dates checked |
| Shared goal and encouragement | Crew | Invite-only group; no global ranking or stranger feed |
| Solo arrival | Crew empty state | Honest availability and a direct solo start; no fictional friends |
| Streaks, milestones, recap | Progress | Separate card spacing; history-derived rewards without punishment |
| Custom movement and duration | Onboarding and preferences | Labelled edit/time icons, validated dialogs; 2–60 minute plan and 1–7 days |
| Private reflection | Activity history | Optional and excluded from crew feed and copied recap |

Guide pages 10/16: explain value beyond group chat; open without login/install. Small crews are our product choice, not an explicit maximum in the brief. Keep guest sessions for review access. An AI companion is deferred: label it as AI, opt in to specific context, never share private reflections by default, and keep provider keys server-side. Chat adds moderation, retention and recovery work without proving the core shared fitness loop.

Production still requires a deployed API and database; hiding a demo badge does not create shared persistence. API_BASE_URL is the backend address, not a Google or AI API key. Database credentials stay on the backend. No live provider has been added in this pass.

## Compact dashboard and companion execution

Placement: Today combines weekly credits and day markers in one compact card and replaces the large guidance banner with concise guidance/manual logging. Movement and duration each have a matching Custom selection chip alongside their presets. Scrolling remains for history, small screens and accessibility rather than hiding content to force one screen.

Crew hosts a labelled optional AI companion above real crew activity. It offers movement/rest/sleep/balanced-eating conversation through a server-configured OpenRouter model, not invented human friends. Explicit consent, saved conversation context, deletion and unavailable/error states are implemented. No activity/reflection data is automatically shared. Settings offers two guest spaces; no login gate is introduced. Both spaces on the same device are accessible without authentication, clearly explained.

Verification includes a local provider stub: guest isolation, consent, prior-turn context, retry idempotency and conversation deletion. Live credentials/provider calls, voice integration, device scrolling quality and production deployment remain unverified. Voice requires an application runtime audio integration; ChatGPT Sound tools are not an embedded web-app service. No simulated voice controls are shown.
