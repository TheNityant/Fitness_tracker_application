# Verification record

## Screenshot-guided layout pass

The app frame now wraps the Navigator, including workouts and dialogs. Workout finish/pause actions sit in a safe-area footer while guidance scrolls. Today puts its start action before the weekly summary so the core action is available without scrolling. Onboarding uses a smaller hero with the badge below the orbit. A shared explicit lime selection style covers onboarding, preference editing and manual logging.

Four regression cases check selection contrast and orbit/badge separation, a start action reachable at 360×640, plus pushed workouts at 1280×900 and 320×568: frame width, reachable pause/resume, footer position and leave confirmation without saving. Local Dart analysis and formatting passed. The CI run for the pushed commit is authoritative for runtime tests and release compilation. Physical-device/browser visual review remains outstanding.

## Second optimization pass

Changes cover profile editing, past-day logging, weekly recaps/milestones, narrow-screen and reduced-motion behavior, explicit cached-session recovery, crew aggregation/capacity/cleanup, and bounded request limits. Source formatting and whitespace checks passed locally. Tests for the new behavior are checked in; use the GitHub Actions run for the current commit to verify their result. GitHub Actions run [51575724114](https://github.com/TheNityant/Fitness_tracker_application/actions/runs/51575724114) passed on commit `9041725`: 14 Flutter tests, analysis, release web build and 11 backend tests including PostgreSQL. No new local runtime-test pass is claimed for this pass: automatic approval review stopped a dependency-restore process after flagging a possible cloud instance-metadata connection. That process was not retried; clean GitHub Actions is the verification route.

## Baseline implementation at 509f576

Verified against the implementation prepared on **24 December 2026**, using Flutter **3.41.5**, Dart **3.11.3**, Maven **3.9.12** and Java **21.0.13.1**.

## Passed locally

- `flutter analyze --no-pub`: **no issues found**.
- `flutter test --no-pub`: **8 tests passed**. Includes 320px crew layout, 360px home/progress, desktop width capped at 440px, duplicate local submissions, history rules and saving a 10,000-character reflection through the actual editor widget.
- `flutter build web --release --no-pub --no-web-resources-cdn`: **built build/web**. JavaScript release compilation and the Wasm dry run succeeded. Manrope and renderer assets are bundled; no runtime font download is required.
- Maven `verify`: **6 backend tests passed**, JAR packaged successfully. Tests cover guest isolation, owner-only mutation, retry idempotency, 10,000-character storage, oversized/future rejection, real crew membership, private reflections, cheer idempotency, progress rules and guest-data deletion.
- Real HTTP smoke test against the packaged JAR: **passed**. Two synthetic guests created/joined a crew; one saved a 10,000-character reflection and retried the same activity; the other saw shared activity but no private history/reflection. Cheer, activity deletion and crew-credit recalculation also passed.

The environment's Java runtime contains compiler modules but lacks the full JDK `ct.sym` file, so the local Maven invocation used source/target 21 instead of `--release 21`. The repository still specifies Java 21; its CI uses a full Temurin JDK 21. Dependencies and SDK archives were fetched from official sources with certificate validation; Flutter and bundled font downloads were checksum-verified.

## Not yet verified

- PostgreSQL passed in the second-pass CI run above; local PostgreSQL/Docker execution remains unavailable.
- Actual browser visual inspection could not be completed: the cloud browser could not reach the local preview. Widget/layout tests passed, but this does not certify mobile Safari, Chrome/Edge device behavior or final visual quality.
- Android APK build, signing and physical-device behavior have not been tested. Android scaffolding was regenerated with the pinned Flutter SDK and Internet permission added.
- AWS provisioning, Amplify token renewal, production PostgreSQL, Vercel publishing, TLS/CORS on the final domains, backups/restore and public incognito checks remain launch work.

## Corrections made during verification

Tests exposed and led to fixes for a mobile section-heading overflow, a narrow crew-count row overflow, and disposing an editor controller before the closing sheet animation finished. The regression test now opens and saves a long reflection on a 320px viewport without framework exceptions.

## Next manual run

Follow the root README to run Edge locally, then run API mode with two browser profiles. Check copy/paste invites, timer pause/resume, keyboard layout, long emoji/multiline reflections, deletion confirmation, refresh persistence and connection failures. Review the launch runbook before exposing the API publicly.
