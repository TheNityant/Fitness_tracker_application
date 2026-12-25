# Preview redesign and functionality plan

The working source is Fitness_tracker_application only. Habit Tracker stays untouched.

## Direction

Product: approachable movement with private progress and optional company.
Character: steady, companionable, direct.
World: a personal training log, not a marketing landing page.
Moments: actual weekly movement and earned achievements; no invented social proof.
Signature: today has an outlined day marker; completed days have a check.

## Audit and reference use

- Unslop by Damir Sokolovsky (https://github.com/heydamir/unslop), CC BY 4.0: applied its spacing, restrained chrome, sentence-case copy and real-data guidance. Local reference clone stays outside app source.
- Hallmark by Together AI (https://github.com/Nutlope/hallmark), MIT: applied its app-screen redesign/kept-wiring guidance and accessibility floor. HTML/CSS lint cannot certify Flutter's canvas. Do not report its DOM checks as a Flutter pass.
- Astryx (https://github.com/meta/astryx), MIT: public component and theming documentation as reference, not a Flutter dependency.
- 21st (https://21st.dev): public references only. Authenticated MCP was unavailable; user approved the public-reference approach. No claim of MCP tool execution.

Observed problems: repeated oversized cards, tracked uppercase labels, progress headline separated from its evidence, controls competing with copy, no grouped conversation list. Preserve Manrope, dark/lime default, guest persistence, all mutations and privacy/consent text. Introduce compact numeric evidence, coherent selectable themes and grouped conversations. Delete no routes/files.

## Ordered checklist

1. [x] Restyle shared controls and redesign Progress using genuine history; retain every action.
2. [x] Persist optional dark accent themes in Settings; keep recruiter lime default and avoid adding onboarding steps.
3. [x] Review past/current/future days; only current day can start a timer. Manual backdated logs remain explicitly self-reported.
4. [x] Single-use invitation claims with permanent server membership and clear browser-storage limits.
5. [x] Crew conversation with member-only access, bounded messages, refresh/error states and deletion/privacy rules.
6. [x] Two opt-in AI personas, independent contexts and no automatic journal sharing.
7. [x] Implement Gemini live audio integration with server credentials, bounded sessions, microphone consent, transcripts/context and failure states. Protocol/provider fixtures are checked in; live voice remains unverified until credentials and device checks.
8. [x] Cross-screen regression tests at narrow phones/desktop, enlarged text, keyboard and reduced motion; release compilation and PostgreSQL migration checks.
9. [x] Exact verification report and local backend instructions. No unconditional/perfect certification: report the checks and remaining limits.

Visual review: widget geometry/behavior checks cover Flutter layout; physical browser/audio checks remain separate. Preview changes are reversible. Required mobile-only frame overrides the references' desktop-dashboard layouts. Existing consent/legal text stays verbatim. No static-copy HTML preview is substituted for the Flutter app.

## Recorded checks

UI stage d870e50: Actions run 51649089905 passed 25 Flutter tests, analysis, release build and 13 backend tests. Actual Flutter raster captures with bundled Manrope/Material icons were inspected. A fresh-context design review identified day/nav semantics, settings ordering and chat discoverability, addressed in the functionality stage. This is a Flutter widget render review, not a physical-browser voice certification.

Local Flutter runtime tests were blocked by automatic approval review after a possible instance-metadata connection was flagged. That execution path was not retried; GitHub Actions is the runtime verification route. Local Dart analysis/formatting and dependency-free Node protocol checks run separately.

Reference snapshots: Unslop 7b01aa91a3f0074dadc00d6d4b3d098ab12dcbfd; Hallmark 04977e15f3dfd6ee4b74c887dac3eb52665d6c92. The guides' CSS scaffolding/DOM checks are not represented as Flutter checks. No photos, marketing metrics or fictional user activity were added to the app; preview test data exists only in tests.

## Final manual acceptance still open

- Configure a real provider key/model and test speech quality, microphone permission denial, End during connecting, interruption, reconnect and read-aloud on actual browsers.
- Review scrolling and all selected themes on the user's devices. Widget rasters and geometry checks do not prove browser performance.
- Public hosting, final origin CORS/TLS, provider budgets and operational retention/backups are outside this preview implementation.

Fresh-context finish review on the final captures found no visible overlap in the four supplied 390px views, but identified voice provisioning failure/cancel/replacement state defects. A centralized Dart stop/generation guard and dedicated fake-voice lifecycle tests address these; live-provider behavior is not inferred from those tests. A legacy migration fixture verifies that existing consent/history survives the persona upgrade and cascades on guest deletion.

## User feedback follow-up

- [x] Explicit 12px row gaps for wrapped choices on onboarding, preferences and manual logging.
- [x] Fixed back action for Settings/preferences without saving; preview guest switch moved under Preview tools.
- [x] Additional-session copy and duplicate manual-log confirmation; weekly day credit remains distinct-day based.
- [x] Shared sent/received message bubbles and separate restrained static wallpapers; contextual owner-only message deletion with confirmation.
- [x] Web profile photo picker, bounded/re-encoded thumbnails, persistence/removal and crew visibility, excluded from AI.
- [x] Crew-owner deletion and transfer with a forward migration for existing crews.
- [x] NVIDIA-compatible text configuration and accurate provider labelling; Gemini voice retained.

New CI fixtures cover spacing/back navigation, duplicate confirmation, chat alignment, photo persistence/validation, owner authorization/cleanup/transfer and legacy migration. Exact passing status belongs to the current Actions run. The photo picker and physical-device/microphone interactions remain manual acceptance. No animation loop is added to conversations: static low-contrast patterns avoid competing with readable messages or introducing scroll work. No food/calorie/form-diagnosis feature or AssemblyAI runtime is claimed.
